import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:aji_tfarraj/app/copywriting/copy_fr.dart' show ChargePublicCopy;
import 'package:aji_tfarraj/app/copywriting/cp_space_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/design_system/states.dart';
import 'package:aji_tfarraj/app/design_system/components/loading/skeleton_loader.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/charge_public/data/charge_public_repository.dart';
import 'package:aji_tfarraj/features/charge_public/domain/cp_history.dart';
import 'package:aji_tfarraj/features/charge_public/presentation/cp_ranking_tab.dart'
    show CpAvatar;

/// L'historique complet de l'argent du chargé public : chaque gain, chaque
/// retrait, et chaque retenue avec sa raison — filtres, recherche et pages.
class CpHistoryScreen extends ConsumerStatefulWidget {
  const CpHistoryScreen({super.key, this.initialGroup = CpHistoryGroup.all});

  final CpHistoryGroup initialGroup;

  @override
  ConsumerState<CpHistoryScreen> createState() => _CpHistoryScreenState();
}

class _CpHistoryScreenState extends ConsumerState<CpHistoryScreen> {
  late CpHistoryGroup _group = widget.initialGroup;
  CpHistoryPeriod _period = CpHistoryPeriod.all;
  String _query = '';

  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  final List<CpHistoryEntry> _entries = [];
  CpHistorySummary? _summary;
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  /// Chaque changement de filtre repart de zéro ; une réponse arrivée pour
  /// d'anciens filtres est jetée.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 400) _loadMore();
  }

  Future<void> _reload() async {
    _generation++;
    setState(() {
      _entries.clear();
      _summary = null;
      _page = 0;
      _hasMore = true;
      _error = null;
      _loading = false;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref.read(chargePublicRepositoryProvider).fetchHistory(
            group: _group,
            period: _period,
            query: _query,
            page: _page + 1,
          );
      if (!mounted || generation != _generation) return;
      setState(() {
        _entries.addAll(page.entries);
        _summary = page.summary;
        _page = page.page;
        _hasMore = page.hasMore;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (text.trim() == _query) return;
      _query = text.trim();
      _reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final h = strings.cpHistory;
    final cp = strings.cp;

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(title: Text(h.title)),
      body: Column(
        children: [
          // Les filtres restent en haut pendant qu'on fait défiler.
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
            child: TextField(
              controller: _search,
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: h.searchHint,
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _search.clear();
                          _onSearch('');
                          setState(() {});
                        },
                      ),
                isDense: true,
                filled: true,
                fillColor: AppColors.cardDarkElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Le genre : les quatre toujours visibles, « Retenues » compris.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                for (final (i, g) in CpHistoryGroup.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: CpHistoryChip(
                      label: h.group(g.api ?? 'all'),
                      icon: _groupIcon(g),
                      selected: _group == g,
                      expanded: true,
                      onTap: () {
                        if (_group == g) return;
                        _group = g;
                        _reload();
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          // La période, elle aussi d'un seul coup d'œil.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                for (final (i, p) in const [
                  CpHistoryPeriod.all,
                  CpHistoryPeriod.month,
                  CpHistoryPeriod.days30,
                  CpHistoryPeriod.days90,
                ].indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: CpHistoryChip(
                      label: h.period(p.api ?? 'all'),
                      selected: _period == p,
                      subtle: true,
                      expanded: true,
                      onTap: () {
                        if (_period == p) return;
                        _period = p;
                        _reload();
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.accentInk,
              onRefresh: _reload,
              child: _list(context, h, cp),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, CpHistoryCopy h, ChargePublicCopy cp) {
    final filtered = _group != CpHistoryGroup.all ||
        _period != CpHistoryPeriod.all ||
        _query.isNotEmpty;

    // Premier chargement.
    if (_entries.isEmpty && _loading) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SkeletonLoader.card(height: 84),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < 5; i++) ...[
            SkeletonLoader.card(height: 64),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      );
    }
    if (_entries.isEmpty && _error != null) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          ErrorState(message: h.loadError, retryText: h.retry, onRetry: _reload),
        ],
      );
    }

    final items = <Widget>[];
    if (_summary != null && _summary!.count > 0) {
      items.add(CpHistorySummaryCard(summary: _summary!, h: h, money: cp.money));
      if (_summary!.corrections > 0 && _group != CpHistoryGroup.correction) {
        items.add(Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: _CorrectionsHint(
            text: h.corrections(_summary!.corrections),
            onTap: () {
              _group = CpHistoryGroup.correction;
              _reload();
            },
          ),
        ));
      }
      items.add(const SizedBox(height: AppSpacing.md));
    }

    if (_entries.isEmpty) {
      items.add(Padding(
        padding: const EdgeInsets.only(top: 60),
        child: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: filtered ? h.emptyFiltered : h.empty,
        ),
      ));
    } else {
      DateTime? lastDay;
      for (final e in _entries) {
        final at = e.at;
        final day = at == null ? null : DateTime(at.year, at.month, at.day);
        if (day != null && day != lastDay) {
          lastDay = day;
          items.add(Padding(
            padding: const EdgeInsets.only(
                top: AppSpacing.md, bottom: AppSpacing.xs),
            child: Text(_dayLabel(day, h),
                style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textMuted, fontWeight: FontWeight.w600)),
          ));
        }
        items.add(CpHistoryTile(
          entry: e,
          onTap: () => showCpHistoryEntry(context, e),
        ));
      }
      items.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Center(
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : _error != null
                  ? TextButton.icon(
                      onPressed: _loadMore,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(h.retry))
                  : !_hasMore
                      ? Text(h.end,
                          style: AppTypography.caption
                              .copyWith(color: AppColors.textMuted))
                      : const SizedBox(height: 22),
        ),
      ));
    }

    return ListView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg,
          AppSpacing.lg + MediaQuery.of(context).padding.bottom),
      children: items,
    );
  }

  static IconData? _groupIcon(CpHistoryGroup g) => switch (g) {
        CpHistoryGroup.gain => Icons.south_west_rounded,
        CpHistoryGroup.withdrawal => Icons.payments_outlined,
        CpHistoryGroup.correction => Icons.undo_rounded,
        CpHistoryGroup.all => null,
      };
}

String _dayLabel(DateTime day, CpHistoryCopy h) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (day == today) return h.today;
  if (day == today.subtract(const Duration(days: 1))) return h.yesterday;
  return h.day(day);
}

// ─────────────────────────────────────────────
// Les derniers mouvements (accueil, gains)
// ─────────────────────────────────────────────

/// Les dernières lignes de l'historique, et le lien vers tout l'historique.
/// Rien si le serveur n'a pas encore l'historique (ancienne version).
class CpRecentMoves extends ConsumerWidget {
  const CpRecentMoves({super.key, this.limit = 5});

  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(stringsProvider).cpHistory;
    final page = ref.watch(cpRecentMovesProvider).valueOrNull;
    if (page == null || page.entries.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(h.recentTitle,
                    style: AppTypography.h4
                        .copyWith(fontWeight: FontWeight.w600)),
              ),
              GestureDetector(
                onTap: () => openCpHistory(context),
                child: Text(h.seeAll,
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final e in page.entries.take(limit))
            CpHistoryTile(
              entry: e,
              onTap: () => showCpHistoryEntry(context, e),
            ),
        ],
      ),
    );
  }
}

void openCpHistory(BuildContext context,
    {CpHistoryGroup group = CpHistoryGroup.all}) {
  Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
    builder: (_) => CpHistoryScreen(initialGroup: group),
  ));
}

// ─────────────────────────────────────────────
// Une ligne
// ─────────────────────────────────────────────

/// Le titre d'une ligne, avec le poste du staff traduit.
String cpHistoryTitle(AppStrings strings, CpHistoryEntry e) =>
    strings.cpHistory.lineTitle(
      e.kind,
      person: e.guestName,
      other: e.counterpart,
      label: e.kind == 'staff_pay' && e.label != null
          ? strings.staffPay.position(e.label!)
          : e.label,
      people: e.people,
    );

class CpHistoryTile extends ConsumerWidget {
  const CpHistoryTile({super.key, required this.entry, this.onTap});

  final CpHistoryEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final h = strings.cpHistory;
    final e = entry;
    final tone = _Tone.of(e);

    final subtitle = [
      if (e.show != null) e.show!,
      if (e.episodeDate != null) h.shortDate(e.episodeDate!),
      if (e.show == null && e.episodeDate == null && e.at != null)
        h.shortDate(e.at!),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: tone.background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tone.border),
            ),
            child: Row(
              children: [
                _LineIcon(entry: e, tone: tone),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cpHistoryTitle(strings, e),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyMedium
                              .copyWith(fontWeight: FontWeight.w600)),
                      if (subtitle.isNotEmpty)
                        Text(subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall
                                .copyWith(color: AppColors.textMuted)),
                      if (e.moved || e.isTakeBack) ...[
                        const SizedBox(height: 4),
                        _Badge(
                          text: e.moved
                              ? h.movedBadge
                              : e.kind == 'left' && e.was != null
                                  ? h.wasWorth(e.was!)
                                  : h.takenBadge,
                          color: e.moved
                              ? AppColors.textMuted
                              : AppColors.errorDark,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  _signed(e.amount, strings.cp.money),
                  style: AppTypography.bodyMedium.copyWith(
                    color: tone.amount,
                    fontWeight: FontWeight.w700,
                    decoration: e.moved ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _signed(int amount, String Function(int) money) => amount > 0
    ? '+${money(amount)}'
    : amount < 0
        ? '−${money(-amount)}'
        : money(0);

/// Les couleurs d'une ligne : vert ce qui entre, neutre un retrait, rouge
/// une retenue — et grisé un gain repris ensuite.
class _Tone {
  const _Tone(this.amount, this.icon, this.background, this.border);

  final Color amount;
  final Color icon;
  final Color background;
  final Color border;

  static _Tone of(CpHistoryEntry e) {
    if (e.moved) {
      return _Tone(AppColors.textMuted, AppColors.textMuted,
          AppColors.cardDarkElevated, AppColors.border);
    }
    if (e.isCorrection) {
      return _Tone(
          e.amount == 0 ? AppColors.textMuted : AppColors.errorDark,
          AppColors.errorDark,
          AppColors.errorDark.withValues(alpha: 0.05),
          AppColors.errorDark.withValues(alpha: 0.25));
    }
    if (e.isWithdrawal) {
      return _Tone(AppColors.textPrimary, AppColors.accentInk,
          AppColors.cardDarkElevated, AppColors.border);
    }
    return _Tone(AppColors.successDark, AppColors.successDark,
        AppColors.cardDarkElevated, AppColors.border);
  }
}

IconData _kindIcon(String kind) => switch (kind) {
      'guest' => Icons.person_rounded,
      'returned' => Icons.reply_rounded,
      'swap_in' => Icons.swap_horiz_rounded,
      'walk_in' => Icons.directions_walk_rounded,
      'own_visit' => Icons.event_seat_rounded,
      'staff_pay' => Icons.badge_outlined,
      'transfer_in' => Icons.call_received_rounded,
      'credit' => Icons.add_circle_outline,
      'payment' => Icons.payments_outlined,
      'taken' => Icons.undo_rounded,
      'duplicate' => Icons.people_alt_outlined,
      'swap_out' => Icons.swap_horiz_rounded,
      'left' => Icons.logout_rounded,
      'transfer_out' => Icons.call_made_rounded,
      'debit' => Icons.remove_circle_outline,
      _ => Icons.circle_outlined,
    };

class _LineIcon extends StatelessWidget {
  const _LineIcon({required this.entry, required this.tone});

  final CpHistoryEntry entry;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    final icon = Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: tone.icon,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.backgroundWhite, width: 2),
      ),
      child: Icon(_kindIcon(entry.kind), size: 12, color: Colors.white),
    );

    // Une personne : sa photo, et le genre de la ligne en pastille.
    if (entry.guestName != null) {
      return SizedBox(
        width: 44,
        height: 44,
        child: Stack(
          children: [
            CpAvatar(
                name: entry.guestName!, url: entry.guestAvatarUrl, radius: 20),
            PositionedDirectional(end: 0, bottom: 0, child: icon),
          ],
        ),
      );
    }
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: tone.icon.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(_kindIcon(entry.kind), size: 20, color: tone.icon),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text,
          style: AppTypography.labelSmall.copyWith(
              color: color, fontWeight: FontWeight.w600, fontSize: 11)),
    );
  }
}

// ─────────────────────────────────────────────
// Le résumé
// ─────────────────────────────────────────────

class CpHistorySummaryCard extends StatelessWidget {
  const CpHistorySummaryCard(
      {super.key, required this.summary, required this.h, required this.money});

  final CpHistorySummary summary;
  final CpHistoryCopy h;
  final String Function(int) money;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, String value, Color color) => Expanded(
          child: Column(
            children: [
              Text(value,
                  maxLines: 1,
                  style: AppTypography.labelLarge
                      .copyWith(color: color, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label,
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textMuted)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md, horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            cell(h.totalIn, '+${money(summary.totalIn)}', AppColors.successDark),
            VerticalDivider(color: AppColors.border, width: 1),
            cell(h.totalOut, '−${money(summary.totalOut)}',
                summary.totalOut > 0
                    ? AppColors.errorDark
                    : AppColors.textMuted),
            VerticalDivider(color: AppColors.border, width: 1),
            cell(h.net, _signed(summary.net, money), AppColors.textPrimary),
          ],
        ),
      ),
    );
  }
}

class _CorrectionsHint extends StatelessWidget {
  const _CorrectionsHint({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.errorDark.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              const Icon(Icons.info_outline,
                  size: 18, color: AppColors.errorDark),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(text,
                    style: AppTypography.labelSmall.copyWith(
                        color: AppColors.errorDark,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CpHistoryChip extends StatelessWidget {
  const CpHistoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.subtle = false,
    this.expanded = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  /// La période : moins forte que le genre.
  final bool subtle;

  /// Prend toute la largeur donnée (une rangée de parts égales).
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (subtle ? AppColors.textPrimary : AppColors.secondary)
        : AppColors.backgroundWhite;
    final fg = selected
        ? (subtle ? AppColors.backgroundWhite : Colors.white)
        : AppColors.textSecondary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
            horizontal: expanded ? 6 : 12, vertical: subtle ? 5 : 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? bg : AppColors.border),
        ),
        child: _content(fg),
      ),
    );
  }

  Widget _content(Color fg) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
        ],
        Text(label,
            maxLines: 1,
            style: AppTypography.labelSmall
                .copyWith(color: fg, fontWeight: FontWeight.w600)),
      ],
    );
    if (!expanded) return row;
    return Center(child: FittedBox(fit: BoxFit.scaleDown, child: row));
  }
}

// ─────────────────────────────────────────────
// La fiche d'une ligne : pourquoi
// ─────────────────────────────────────────────

void showCpHistoryEntry(BuildContext context, CpHistoryEntry entry) {
  showModalBottomSheet<void>(
    // Au-dessus de la barre d'onglets flottante, pas dessous.
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceOverlay,
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusXl)),
    ),
    builder: (_) => CpHistoryEntrySheet(entry: entry),
  );
}

@visibleForTesting // public pour qu'un test l'ouvre sans compte chargé public
class CpHistoryEntrySheet extends ConsumerWidget {
  const CpHistoryEntrySheet({super.key, required this.entry});

  final CpHistoryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final h = strings.cpHistory;
    final e = entry;
    final tone = _Tone.of(e);
    final own = e.kind == 'left' && e.guestName == null;
    final why = h.explain(
      e.kind,
      person: e.guestName,
      other: e.counterpart,
      show: e.show,
      date: e.episodeDate != null ? h.day(e.episodeDate!) : null,
      reason: e.reason,
      was: e.was,
      people: e.people,
      own: own,
    );
    final leftReason = e.kind == 'left' && e.reason != null
        ? strings.departures.reason(e.reason!)
        : null;

    final facts = <(String, String)>[
      if (e.guestName != null) (h.factGuest, e.guestName!),
      if (e.show != null) (h.factShow, e.show!),
      if (e.episodeDate != null) (h.factEpisode, h.day(e.episodeDate!)),
      if (e.counterpart != null) (h.factOther, e.counterpart!),
      if (leftReason != null) (h.factReason, leftReason),
      if ((e.kind == 'payment' || e.kind == 'transfer_in' ||
              e.kind == 'transfer_out') &&
          e.label?.isNotEmpty == true)
        (h.factNote, e.label!),
      if (e.at != null) (h.factDate, h.dateTime(e.at!)),
    ];

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(child: _LineIcon(entry: e, tone: tone)),
              const SizedBox(height: AppSpacing.md),
              Text(
                _signed(e.amount, strings.cp.money),
                textAlign: TextAlign.center,
                style: AppTypography.h1.copyWith(
                  color: tone.amount,
                  fontWeight: FontWeight.w800,
                  decoration: e.moved ? TextDecoration.lineThrough : null,
                ),
              ),
              if (e.kind == 'left' && e.was != null)
                Text(h.wasWorth(e.was!),
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.textMuted)),
              const SizedBox(height: AppSpacing.xs),
              Text(cpHistoryTitle(strings, e),
                  textAlign: TextAlign.center,
                  style: AppTypography.h4
                      .copyWith(fontWeight: FontWeight.w600)),
              if (e.moved) ...[
                const SizedBox(height: AppSpacing.sm),
                Center(child: _Badge(text: h.movedBadge, color: AppColors.textMuted)),
              ],
              if (why.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: e.isCorrection
                        ? AppColors.errorDark.withValues(alpha: 0.06)
                        : AppColors.secondary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.help_outline_rounded,
                              size: 18,
                              color: e.isCorrection
                                  ? AppColors.errorDark
                                  : AppColors.accentInk),
                          const SizedBox(width: 6),
                          Text(h.whyTitle,
                              style: AppTypography.labelLarge
                                  .copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(why,
                          style: AppTypography.bodyMedium
                              .copyWith(height: 1.45)),
                    ],
                  ),
                ),
              ],
              if (facts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(h.detailsTitle,
                    style: AppTypography.labelLarge
                        .copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: AppSpacing.xs),
                for (final (label, value) in facts)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 110,
                          child: Text(label,
                              style: AppTypography.bodySmall
                                  .copyWith(color: AppColors.textMuted)),
                        ),
                        Expanded(
                          child: Text(value,
                              style: AppTypography.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
              ],
              if (e.isCorrection) ...[
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    router.push(Routes.support);
                  },
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: Text(h.askSupport),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
