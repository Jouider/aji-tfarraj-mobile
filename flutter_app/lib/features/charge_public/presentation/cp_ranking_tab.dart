import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aji_tfarraj/app/copywriting/cp_space_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/design_system/states.dart';
import 'package:aji_tfarraj/app/design_system/components/loading/skeleton_loader.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/features/charge_public/data/charge_public_repository.dart';
import 'package:aji_tfarraj/features/charge_public/domain/cp_ranking.dart';

/// Les couleurs des médailles : l'or de la charte, l'argent, le bronze.
const _gold = AppColors.secondary;
const _silver = Color(0xFFA7B0BE);
const _bronze = Color(0xFFCD7F32);

Color _medal(int rank) => switch (rank) {
      1 => _gold,
      2 => _silver,
      3 => _bronze,
      _ => AppColors.border,
    };

/// L'onglet « Classement » de l'espace chargé public : qui a fait venir le
/// plus de monde, sur la période et l'émission choisies.
///
/// D'un autre chargé public on ne voit que son rang, son prénom, l'initiale
/// de son nom, sa photo et le nombre de personnes venues — jamais son argent.
/// Public Media n'y est jamais (le serveur l'écarte).
class CpRankingTab extends ConsumerStatefulWidget {
  const CpRankingTab({super.key, this.onShare});

  /// « Sois le premier » : ouvre l'onglet Partager.
  final VoidCallback? onShare;

  @override
  ConsumerState<CpRankingTab> createState() => _CpRankingTabState();
}

class _CpRankingTabState extends ConsumerState<CpRankingTab> {
  CpRankingPeriod _period = CpRankingPeriod.month;
  int? _showId;

  /// Les émissions du dernier chargement : le filtre reste là pendant qu'une
  /// autre période charge.
  List<CpRankingShow> _shows = const [];

  Future<void> _pickShow(CpRankingCopy c) async {
    final picked = await showModalBottomSheet<int>(
      // Au-dessus de la barre d'onglets flottante, pas dessous.
      useRootNavigator: true,
      context: context,
      backgroundColor: AppColors.surfaceOverlay,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusXl)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
                child: Text(c.pickShow, style: AppTypography.h4),
              ),
              _ShowOption(
                label: c.allShows,
                selected: _showId == null,
                onTap: () => Navigator.of(ctx).pop(-1),
              ),
              for (final s in _shows)
                _ShowOption(
                  label: s.title,
                  selected: _showId == s.id,
                  onTap: () => Navigator.of(ctx).pop(s.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _showId = picked == -1 ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(stringsProvider).cpRanking;
    final query = (_period, _showId);
    final async = ref.watch(cpRankingProvider(query));

    final data = async.valueOrNull;
    if (data != null && data.shows.isNotEmpty) _shows = data.shows;
    final showTitle = _showId == null
        ? c.allShows
        : _shows
                .where((s) => s.id == _showId)
                .map((s) => s.title)
                .firstOrNull ??
            c.allShows;

    return RefreshIndicator(
      color: AppColors.accentInk,
      onRefresh: () => ref.refresh(cpRankingProvider(query).future),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg + AppSpacing.navBarClearance(context),
        ),
        children: [
          // La période.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final p in CpRankingPeriod.values) ...[
                  _Pill(
                    label: c.period(p.api),
                    selected: _period == p,
                    onTap: () => setState(() => _period = p),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // L'émission.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Pill(
              label: showTitle,
              icon: Icons.live_tv_outlined,
              trailing: Icons.expand_more,
              selected: _showId != null,
              onTap: _shows.isEmpty ? null : () => _pickShow(c),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ...async.when(
            skipLoadingOnRefresh: true,
            loading: () => [const _RankingSkeleton()],
            error: (e, _) => [
              const SizedBox(height: AppSpacing.xl),
              ErrorState(
                message: c.loadError,
                retryText: c.retry,
                onRetry: () => ref.invalidate(cpRankingProvider(query)),
              ),
            ],
            data: (r) => _content(r, c),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(CpRanking r, CpRankingCopy c) {
    final top = r.top;
    final podium = top.take(3).toList();
    final rest = top.skip(3).toList();
    final meListed = top.any((row) => row.isMe);

    return [
      if (r.prize != null) ...[
        _PrizeBanner(title: c.prizeTitle, text: r.prize!),
        const SizedBox(height: AppSpacing.md),
      ],
      CpMyPlaceCard(me: r.me, total: r.total, c: c),
      const SizedBox(height: AppSpacing.xl),
      if (top.isEmpty) ...[
        EmptyState(
          icon: Icons.emoji_events_outlined,
          title: c.empty,
          description: c.emptyHint,
          actionText: widget.onShare != null ? c.shareCta : null,
          onAction: widget.onShare,
        ),
      ] else ...[
        _Podium(rows: podium, c: c),
        if (rest.isNotEmpty || (!meListed && r.me.rank != null)) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(c.listTitle,
              style: AppTypography.h4.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.sm),
          for (final (i, row) in rest.indexed)
            _Appear(index: i, child: _RankRow(row: row, c: c)),
          // Au-delà des 50 premiers : sa propre ligne, à part.
          if (!meListed && r.me.rank != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Center(
                child: Text('···',
                    style: AppTypography.h4
                        .copyWith(color: AppColors.textMuted)),
              ),
            ),
            _RankRow(
              row: CpRankRow(
                  rank: r.me.rank!, name: c.you, came: r.me.came, isMe: true),
              c: c,
            ),
          ],
        ],
      ],
      const SizedBox(height: AppSpacing.lg),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(c.privacyNote,
                style: AppTypography.caption
                    .copyWith(color: AppColors.textMuted)),
          ),
        ],
      ),
    ];
  }
}

// ─────────────────────────────────────────────
// Ma place
// ─────────────────────────────────────────────

/// Sa place, ce qu'il a fait venir et ce qu'il lui manque pour monter.
/// Sert aussi sur l'accueil ([compact]), où un tap ouvre le classement.
class CpMyPlaceCard extends StatelessWidget {
  const CpMyPlaceCard({
    super.key,
    required this.me,
    required this.total,
    required this.c,
    this.compact = false,
    this.onTap,
  });

  final CpRankMe me;
  final int total;
  final CpRankingCopy c;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const onCard = Colors.white;
    final rank = me.rank;

    // La barre : où il en est par rapport à celui de devant.
    final double? progress = switch ((rank, me.gapToNext)) {
      (1, _) => 1.0,
      (_, final gap?) when me.came + gap > 0 => me.came / (me.came + gap),
      _ => null,
    };
    final goal = switch (rank) {
      null => c.notRanked(me.gapToEnter ?? 1),
      1 => c.firstPlace,
      _ when me.gapToNext != null && me.nextName != null =>
        c.gapToNext(me.gapToNext!, me.nextName!),
      _ => null,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [Color(0xFF2A1B10), Color(0xFF5A2A12)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.emoji_events_rounded,
                      size: 18, color: rank != null ? _medal(rank) : _gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(compact ? c.myPlaceMonth : c.myPlace,
                        style: AppTypography.labelMedium
                            .copyWith(color: onCard.withValues(alpha: 0.8))),
                  ),
                  if (onTap != null)
                    Icon(Icons.chevron_right,
                        size: 20, color: onCard.withValues(alpha: 0.7)),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutBack,
                          builder: (_, v, child) => Transform.scale(
                              scale: v,
                              alignment: AlignmentDirectional.centerStart,
                              child: child),
                          child: Text(rank != null ? c.ordinal(rank) : '—',
                              style: AppTypography.h1.copyWith(
                                  color: onCard,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1)),
                        ),
                        if (total > 0)
                          Text(c.outOf(total),
                              style: AppTypography.bodySmall.copyWith(
                                  color: onCard.withValues(alpha: 0.8))),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${me.came}',
                          style: AppTypography.h1.copyWith(
                              color: _gold,
                              fontWeight: FontWeight.w800,
                              height: 1.1)),
                      Text(c.cameLabel(me.came),
                          style: AppTypography.bodySmall.copyWith(
                              color: onCard.withValues(alpha: 0.8))),
                    ],
                  ),
                ],
              ),
              if (goal != null) ...[
                const SizedBox(height: AppSpacing.md),
                if (progress != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => LinearProgressIndicator(
                        value: v,
                        minHeight: 6,
                        backgroundColor: onCard.withValues(alpha: 0.15),
                        valueColor: const AlwaysStoppedAnimation(_gold),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Text(goal,
                    style: AppTypography.bodySmall.copyWith(
                        color: onCard, fontWeight: FontWeight.w600)),
              ],
              if (!compact &&
                  rank != null &&
                  rank > 2 &&
                  me.gapToFirst != null) ...[
                const SizedBox(height: 2),
                Text(c.gapToFirst(me.gapToFirst!),
                    style: AppTypography.caption
                        .copyWith(color: onCard.withValues(alpha: 0.7))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// La carte de l'accueil : sa place ce mois-ci, un tap ouvre le classement.
/// Rien tant qu'elle charge ou si le serveur ne la donne pas.
class CpRankHomeCard extends ConsumerWidget {
  const CpRankHomeCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(stringsProvider).cpRanking;
    final r = ref.watch(cpMyRankProvider).valueOrNull;
    if (r == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: CpMyPlaceCard(
          me: r.me, total: r.total, c: c, compact: true, onTap: onTap),
    );
  }
}

// ─────────────────────────────────────────────
// Podium et liste
// ─────────────────────────────────────────────

class _Podium extends StatelessWidget {
  const _Podium({required this.rows, required this.c});

  final List<CpRankRow> rows;
  final CpRankingCopy c;

  @override
  Widget build(BuildContext context) {
    // 2e — 1er — 3e : le premier au milieu, plus haut.
    final slots = <(CpRankRow?, double)>[
      (rows.length > 1 ? rows[1] : null, 64),
      (rows.isNotEmpty ? rows[0] : null, 92),
      (rows.length > 2 ? rows[2] : null, 48),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (row, height) in slots)
          Expanded(
            child: row == null
                ? const SizedBox.shrink()
                : _PodiumSlot(row: row, height: height, c: c),
          ),
      ],
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot(
      {required this.row, required this.height, required this.c});

  final CpRankRow row;
  final double height;
  final CpRankingCopy c;

  @override
  Widget build(BuildContext context) {
    final color = _medal(row.rank);
    final first = row.rank == 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (first)
            const Text('👑', style: TextStyle(fontSize: 22, height: 1.1)),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 3),
                  boxShadow: row.isMe
                      ? [
                          BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.4),
                              blurRadius: 12)
                        ]
                      : null,
                ),
                child: CpAvatar(
                    name: row.name,
                    url: row.avatarUrl,
                    radius: first ? 34 : 27),
              ),
              Positioned(
                bottom: -9,
                child: Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.backgroundWhite, width: 2),
                  ),
                  child: Text('${row.rank}',
                      style: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            row.isMe ? c.you : row.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: row.isMe ? AppColors.primary : AppColors.textPrimary),
          ),
          Text(c.cameShort(row.came),
              style:
                  AppTypography.caption.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 6),
          // Le socle monte à l'ouverture.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: height),
            duration: Duration(milliseconds: 500 + row.rank * 120),
            curve: Curves.easeOutCubic,
            builder: (_, h, __) => Container(
              height: h,
              width: double.infinity,
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: 0.85),
                    color.withValues(alpha: 0.35),
                  ],
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: h > 30
                  ? Text('${row.came}',
                      style: AppTypography.h3.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w800))
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.row, required this.c});

  final CpRankRow row;
  final CpRankingCopy c;

  @override
  Widget build(BuildContext context) {
    final me = row.isMe;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: me
            ? AppColors.primary.withValues(alpha: 0.10)
            : AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: me
                ? AppColors.primary.withValues(alpha: 0.5)
                : AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text('${row.rank}',
                textAlign: TextAlign.center,
                style: AppTypography.labelLarge.copyWith(
                    color: me ? AppColors.primary : AppColors.textSecondary,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: AppSpacing.sm),
          CpAvatar(name: row.name, url: row.avatarUrl, radius: 18),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(me ? '${row.name} · ${c.you}' : row.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                    fontWeight: me ? FontWeight.w700 : FontWeight.w500)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.groups_rounded, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text('${row.came}',
                  style: AppTypography.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Une photo ronde, ou l'initiale quand il n'y en a pas (ou qu'elle ne charge
/// pas).
class CpAvatar extends StatelessWidget {
  const CpAvatar(
      {super.key, required this.name, this.url, this.radius = 20});

  final String name;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial =
        trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
      foregroundImage: url != null ? NetworkImage(url!) : null,
      onForegroundImageError: url != null ? (_, __) {} : null,
      child: Text(initial,
          style: AppTypography.labelMedium.copyWith(
              color: AppColors.secondaryDark,
              fontWeight: FontWeight.w700,
              fontSize: radius * 0.8)),
    );
  }
}

class _PrizeBanner extends StatelessWidget {
  const _PrizeBanner({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Text('🎁', style: TextStyle(fontSize: 24)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppTypography.labelSmall.copyWith(
                        color: AppColors.secondaryDark,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(text,
                    style: AppTypography.bodyMedium
                        .copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.trailing,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.textSecondary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.secondary : AppColors.backgroundWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppColors.secondary : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 5),
            ],
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall
                      .copyWith(color: fg, fontWeight: FontWeight.w600)),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 3),
              Icon(trailing, size: 16, color: fg),
            ],
          ],
        ),
      ),
    );
  }
}

class _ShowOption extends StatelessWidget {
  const _ShowOption(
      {required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(label,
          style: AppTypography.bodyMedium.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
      trailing: selected
          ? const Icon(Icons.check_rounded, color: AppColors.primary)
          : null,
    );
  }
}

/// Les lignes du classement arrivent l'une après l'autre.
class _Appear extends StatelessWidget {
  const _Appear({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 250 + (index.clamp(0, 10) * 40)),
      curve: Curves.easeOut,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 12), child: child),
      ),
      child: child,
    );
  }
}

class _RankingSkeleton extends StatelessWidget {
  const _RankingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SkeletonLoader.card(height: 130),
        const SizedBox(height: AppSpacing.xl),
        SkeletonLoader.card(height: 170),
        const SizedBox(height: AppSpacing.md),
        SkeletonLoader.card(height: 56),
        const SizedBox(height: AppSpacing.sm),
        SkeletonLoader.card(height: 56),
      ],
    );
  }
}
