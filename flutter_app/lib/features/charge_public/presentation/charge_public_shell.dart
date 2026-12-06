import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/primitives/app_logo.dart';
import 'package:aji_tfarraj/app/design_system/components/glass_nav_bar.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/app/copywriting/copy_fr.dart' show ChargePublicCopy;
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/design_system/states.dart';
import 'package:aji_tfarraj/app/design_system/components/loading/skeleton_loader.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:aji_tfarraj/features/badges/domain/badge.dart';
import 'package:aji_tfarraj/features/badges/presentation/level_badge_card.dart';
import 'package:aji_tfarraj/features/charge_public/data/charge_public_repository.dart';
import 'package:aji_tfarraj/features/charge_public/domain/cp_dashboard.dart';
import 'package:aji_tfarraj/features/charge_public/presentation/wafacash_news.dart';
import 'package:aji_tfarraj/features/charge_public/presentation/wafacash_section.dart';
import 'package:aji_tfarraj/features/charge_public/presentation/cp_mode_provider.dart';
import 'package:aji_tfarraj/features/charge_public/presentation/cp_share_screen.dart';
import 'package:aji_tfarraj/features/charge_public/presentation/cp_history_screen.dart';
import 'package:aji_tfarraj/features/charge_public/presentation/cp_ranking_tab.dart';
import 'package:aji_tfarraj/app/network/api_client.dart' show ApiException;
import 'package:aji_tfarraj/features/tutorials/domain/tutorial.dart';
import 'package:aji_tfarraj/features/tutorials/presentation/tutorial_widgets.dart';

/// "Mode Chargé Public" — a dedicated space with its own bottom nav
/// (Accueil / Partager / Classement / Invités / Gains). Entered from Profile;
/// leave via the header. Fully localized FR + AR (RTL handled by the app's
/// Directionality).
class ChargePublicShell extends ConsumerStatefulWidget {
  const ChargePublicShell({super.key, this.initialTab});

  /// `gains` ouvre directement l'onglet des gains — là où un push Wafacash ou
  /// une retenue doit mener ; `ranking` le classement, `guests` les invités.
  /// Tout autre valeur, ou rien, ouvre l'accueil.
  final String? initialTab;

  static const tabHome = 0;
  static const tabShare = 1;
  static const tabRanking = 2;
  static const tabGuests = 3;
  static const tabEarnings = 4;

  static int indexFor(String? tab) => switch (tab) {
        'gains' => tabEarnings,
        'ranking' => tabRanking,
        'guests' => tabGuests,
        'share' => tabShare,
        _ => tabHome,
      };

  @override
  ConsumerState<ChargePublicShell> createState() => _ChargePublicShellState();
}

class _ChargePublicShellState extends ConsumerState<ChargePublicShell> {
  late int _index = ChargePublicShell.indexFor(widget.initialTab);

  @override
  void didUpdateWidget(covariant ChargePublicShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Un push reçu pendant qu'on est déjà dans l'espace : il ouvre son onglet.
    if (widget.initialTab != oldWidget.initialTab &&
        widget.initialTab != null) {
      _index = ChargePublicShell.indexFor(widget.initialTab);
    }
  }

  void _go(int index) => setState(() => _index = index);

  Future<void> _refreshAll() async {
    ref.invalidate(cpDashboardProvider);
    // Les retraits aussi : un code peut être arrivé entre-temps.
    ref.invalidate(wafacashProvider);
    ref.invalidate(cpRecentMovesProvider);
    ref.invalidate(cpMyRankProvider);
  }

  void _exitToPublicMode() {
    ref.read(cpModeProvider.notifier).setEnabled(false);
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(loginAuthStateProvider).user;
    final dashAsync = ref.watch(cpDashboardProvider);
    final strings = ref.watch(stringsProvider);
    final cp = strings.cp;
    final ranking = strings.cpRanking;

    final titles = [
      cp.tabHome,
      cp.tabShare,
      ranking.tabTitle,
      cp.tabGuests,
      cp.tabEarnings,
    ];

    // Public Media : ses chiffres ne se montrent qu'aux super admins, dans
    // l'administration — jamais dans l'app, même à son propre compte.
    final isPrivate = switch (dashAsync.error) {
      ApiException(code: 'public_media_private') => true,
      _ => false,
    };

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      // La barre d'onglets flotte au-dessus du contenu, comme dans l'espace public.
      extendBody: true,
      appBar: AppBar(
        // Comme les onglets publics : le logo, le nom de l'onglet, les gestes
        // au bout. Le bouton « Mode public » dit dans quel espace on est.
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: AppSpacing.lg,
        title: AppBarBrandTitle(titles[_index]),
        actions: [
          // Le clip de l'onglet ouvert, et les deux autres à côté en pastilles.
          TutorialHelpAction(
            topic: _topicFor(_index),
            only: TutorialTopic.chargePublic,
            color: AppColors.textSecondary,
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: GestureDetector(
              onTap: _exitToPublicMode,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.swap_horiz,
                        size: 16, color: AppColors.primary),
                    const SizedBox(width: 5),
                    Text(cp.modePublic,
                        style: AppTypography.labelSmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: isPrivate
          ? Center(
              child: EmptyState(
                icon: Icons.lock_outline,
                title: ranking.privateTitle,
                description: ranking.privateBody,
              ),
            )
          : switch (_index) {
              // Partager and Classement have their own data source —
              // independent of the dashboard.
              ChargePublicShell.tabShare => const CpShareTab(),
              ChargePublicShell.tabRanking => CpRankingTab(
                  onShare: () => _go(ChargePublicShell.tabShare)),
              _ => dashAsync.when(
                  loading: () => const _CpSkeleton(),
                  error: (e, _) => ErrorState(
                    message: e is ApiException ? e.message : e.toString(),
                    retryText: cp.retry,
                    onRetry: () => ref.invalidate(cpDashboardProvider),
                  ),
                  data: (dash) => RefreshIndicator(
                    color: AppColors.accentInk,
                    onRefresh: _refreshAll,
                    child: switch (_index) {
                      ChargePublicShell.tabHome => _AccueilTab(
                          dash: dash,
                          cp: cp,
                          firstTime: strings.tutorialCpFirstTime,
                          userName: _firstName(user, cp),
                          cpBadge: user?.badges?.chargePublic,
                          onSeeGuests: () =>
                              _go(ChargePublicShell.tabGuests),
                          onSeeRanking: () =>
                              _go(ChargePublicShell.tabRanking),
                          onShare: () => _go(ChargePublicShell.tabShare)),
                      ChargePublicShell.tabGuests =>
                        _InvitesTab(dash: dash, cp: cp),
                      _ => _GainsTab(dash: dash, cp: cp),
                    },
                  ),
                ),
            },
      bottomNavigationBar: GlassNavBar(
        currentIndex: _index,
        onTap: _go,
        items: [
          GlassNavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: cp.navHome),
          GlassNavItem(
              icon: Icons.share_outlined,
              activeIcon: Icons.share,
              label: cp.navShare),
          GlassNavItem(
              icon: Icons.emoji_events_outlined,
              activeIcon: Icons.emoji_events,
              label: ranking.navLabel),
          GlassNavItem(
              icon: Icons.people_outline,
              activeIcon: Icons.people,
              label: cp.navGuests),
          GlassNavItem(
              icon: Icons.account_balance_wallet_outlined,
              activeIcon: Icons.account_balance_wallet,
              label: cp.navEarnings),
        ],
      ),
    );
  }

  /// Le clip qui parle de l'onglet ouvert ; l'accueil ouvre sur « Partager ».
  static TutorialTopic _topicFor(int index) => switch (index) {
        ChargePublicShell.tabGuests => TutorialTopic.cpGuests,
        ChargePublicShell.tabEarnings => TutorialTopic.cpEarnings,
        _ => TutorialTopic.cpShare,
      };

  static String _firstName(dynamic user, ChargePublicCopy cp) {
    final first = user?.firstName as String?;
    if (first != null && first.trim().isNotEmpty) return first.trim();
    final display = user?.displayName as String?;
    if (display != null && display.trim().isNotEmpty) {
      return display.trim().split(' ').first;
    }
    return cp.roleFallbackName;
  }
}

/// Resolve a reservation status to a localized label.
String _statusLabel(ChargePublicCopy cp, bool attended, String? resStatus) {
  if (attended) return cp.statusPresent;
  switch (resStatus) {
    case 'approved':
      return cp.statusApproved;
    case 'contacting':
      return cp.statusContacting;
    case 'checked_in':
      return cp.statusPresent;
    case 'rejected':
      return cp.statusRejected;
    case 'cancelled':
      return cp.statusCancelled;
    case 'expired':
      return cp.statusExpired;
    default:
      return cp.statusPending;
  }
}

/// La marge d'une liste d'onglet : la place de la barre d'onglets en verre
/// en bas, sinon le dernier élément reste dessous.
EdgeInsets _listPadding(BuildContext context) => EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.lg,
      AppSpacing.lg,
      AppSpacing.lg + AppSpacing.navBarClearance(context),
    );

// ─────────────────────────────────────────────
// Accueil
// ─────────────────────────────────────────────

class _AccueilTab extends StatelessWidget {
  final CpDashboard dash;
  final ChargePublicCopy cp;
  final String userName;
  final LevelBadge? cpBadge;
  final VoidCallback onSeeGuests;
  final VoidCallback onSeeRanking;
  final VoidCallback onShare;
  final String firstTime;

  const _AccueilTab({
    required this.dash,
    required this.cp,
    required this.userName,
    required this.cpBadge,
    required this.onSeeGuests,
    required this.onSeeRanking,
    required this.onShare,
    required this.firstTime,
  });

  @override
  Widget build(BuildContext context) {
    final s = dash.stats;
    final hour = DateTime.now().hour;
    final greeting =
        (hour >= 5 && hour < 18) ? cp.greetingMorning : cp.greetingEvening;

    return ListView(
      // Le contenu file sous la barre d'onglets en verre.
      padding: _listPadding(context),
      children: [
        // Personalised greeting
        Text(
          '$greeting,',
          style: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
        ),
        Text(
          '$userName 👋',
          style: AppTypography.h2.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.lg),
        // La première fois seulement : les trois vidéos de l'espace, d'un seul
        // bandeau — comme les tutoriels du mode public.
        TutorialOfferBanner(
          topic: TutorialTopic.cpShare,
          also: const [TutorialTopic.cpGuests, TutorialTopic.cpEarnings],
          message: firstTime,
        ),
        const WafacashNewsBanner(),
        if (cpBadge != null) ...[
          LevelBadgeCard(badge: cpBadge!, isCp: true),
          const SizedBox(height: AppSpacing.lg),
        ],
        _BalanceCard(stats: s, cp: cp, animate: true),
        const SizedBox(height: AppSpacing.lg),
        // Sa place ce mois-ci : de quoi viser plus haut.
        CpRankHomeCard(onTap: onSeeRanking),
        _KpiGrid(stats: s, cp: cp),
        if (s.attendanceRate != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _AttendanceLine(stats: s, cp: cp),
        ],
        const SizedBox(height: AppSpacing.lg),
        _ShareCta(cp: cp, onTap: onShare),
        // Ce qui a bougé dans son argent, avec la raison d'un tap.
        const CpRecentMoves(limit: 3),
        if (dash.byShow.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _SectionHeader(title: cp.earningsByShow),
          const SizedBox(height: AppSpacing.sm),
          ...dash.byShow.take(3).map((r) => _ShowRow(row: r, cp: cp)),
        ],
        if (dash.guests.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _SectionHeader(
              title: cp.recentGuests,
              actionLabel: cp.seeAll,
              onAction: onSeeGuests),
          const SizedBox(height: AppSpacing.sm),
          ...dash.guests.take(3).map((g) => _GuestTile(guest: g, cp: cp)),
        ] else if (dash.referredUsers.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _SectionHeader(
              title: cp.myReferred,
              actionLabel: cp.seeAll,
              onAction: onSeeGuests),
          const SizedBox(height: AppSpacing.sm),
          ...dash.referredUsers
              .take(3)
              .map((u) => _ReferredRow(user: u, cp: cp)),
        ],
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

/// Le solde : la carte de la marque, en orange de la charte. Le dégradé
/// d'action (la moitié sombre) parce qu'on écrit en blanc dessus.
class _BalanceCard extends StatelessWidget {
  final CpStats stats;
  final ChargePublicCopy cp;

  /// Le solde monte jusqu'à sa valeur à l'ouverture (accueil).
  final bool animate;
  const _BalanceCard(
      {required this.stats, required this.cp, this.animate = false});

  @override
  Widget build(BuildContext context) {
    const onCard = Colors.white;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppColors.actionGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(cp.balanceTitle,
                    style: AppTypography.labelMedium
                        .copyWith(color: onCard.withValues(alpha: 0.85))),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: onCard.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.account_balance_wallet_outlined,
                    size: 19, color: onCard),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(
                begin: animate ? 0 : stats.unpaidBalance.toDouble(),
                end: stats.unpaidBalance.toDouble()),
            duration: Duration(milliseconds: animate ? 900 : 1),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => Text(cp.money(v.round()),
                style: AppTypography.h1
                    .copyWith(color: onCard, fontWeight: FontWeight.w800)),
          ),
          // Négatif : une sortie notée après un retrait déjà payé. Les gains
          // suivants le rattrapent.
          if (stats.unpaidBalance < 0) ...[
            const SizedBox(height: 2),
            Text(cp.negativeBalanceNote,
                style: AppTypography.bodySmall
                    .copyWith(color: onCard.withValues(alpha: 0.9))),
          ],
          const SizedBox(height: 12),
          // La part déjà payée de ce qui a été gagné.
          if (stats.earnings > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (stats.paid / stats.earnings).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: onCard.withValues(alpha: 0.22),
                valueColor: const AlwaysStoppedAnimation(onCard),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              _MiniStat(
                  icon: Icons.savings_outlined,
                  label: cp.earnedShort(stats.earnings),
                  color: onCard),
              const SizedBox(width: AppSpacing.lg),
              _MiniStat(
                  icon: Icons.check_circle_outline,
                  label: cp.paidShort(stats.paid),
                  color: onCard),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  const _MiniStat({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color ?? AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(label,
            style: AppTypography.labelSmall
                .copyWith(color: color ?? AppColors.textSecondary)),
      ],
    );
  }
}

class _KpiGrid extends StatelessWidget {
  final CpStats stats;
  final ChargePublicCopy cp;
  const _KpiGrid({required this.stats, required this.cp});

  @override
  Widget build(BuildContext context) {
    // CPs don't earn points — 3 KPIs: brought / attended / pending.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _KpiTile(
              icon: Icons.groups_outlined,
              value: '${stats.brought}',
              label: cp.kpiBrought,
              color: AppColors.accentInk,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _KpiTile(
              icon: Icons.check_circle_outline,
              value: '${stats.attended}',
              label: cp.kpiAttended,
              color: AppColors.accentInk,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _KpiTile(
              icon: Icons.hourglass_empty_rounded,
              value: '${stats.notAttended}',
              label: cp.kpiPending,
              color: AppColors.accentInk,
            ),
          ),
        ],
      ),
    );
  }
}

/// Le vrai taux de présence de ses invités : tournages passés, réservations
/// confirmées. Vert à 80 % et plus, orange à 60 %, rouge en dessous.
class _AttendanceLine extends StatelessWidget {
  final CpStats stats;
  final ChargePublicCopy cp;
  const _AttendanceLine({required this.stats, required this.cp});

  @override
  Widget build(BuildContext context) {
    final rate = stats.attendanceRate!;
    final color = rate >= 80
        ? AppColors.successDark
        : rate >= 60
            ? AppColors.warningDark
            : AppColors.errorDark;

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Row(
        children: [
          Icon(Icons.how_to_reg_outlined, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cp.attendance(rate),
                    style: AppTypography.labelLarge.copyWith(color: color)),
                Text(cp.attendanceDetail(stats.absent, stats.expected),
                    style: AppTypography.caption
                        .copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _KpiTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // La carte de l'espace public : même surface, même rayon, même ombre.
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: color),
              ),
              const SizedBox(width: 8),
              Text(value,
                  style: AppTypography.h2.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style:
                AppTypography.labelSmall.copyWith(color: AppColors.textMuted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Le geste qui fait monter au classement : partager une émission.
class _ShareCta extends StatelessWidget {
  final ChargePublicCopy cp;
  final VoidCallback onTap;
  const _ShareCta({required this.cp, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.secondary.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.campaign_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(cp.shareHeader,
                    style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  gradient: AppColors.actionGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(cp.shareBtn,
                    style: AppTypography.labelSmall.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Invités
// ─────────────────────────────────────────────

class _InvitesTab extends StatefulWidget {
  final CpDashboard dash;
  final ChargePublicCopy cp;
  const _InvitesTab({required this.dash, required this.cp});

  @override
  State<_InvitesTab> createState() => _InvitesTabState();
}

class _InvitesTabState extends State<_InvitesTab> {
  /// all | present | approved | pending | cancelled | taken
  String _filter = 'all';

  /// Does a guest match a filter key?
  bool _match(String f, CpGuest g) {
    switch (f) {
      case 'present':
        return g.attended;
      case 'approved':
        return !g.attended && g.resStatus == 'approved';
      case 'pending':
        return !g.attended &&
            (g.resStatus == null ||
                g.resStatus == 'pending_review' ||
                g.resStatus == 'contacting');
      case 'cancelled':
        return !g.attended &&
            (g.resStatus == 'cancelled' ||
                g.resStatus == 'rejected' ||
                g.resStatus == 'expired');
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dash = widget.dash;
    final cp = widget.cp;

    // Fallback source has no per-guest list yet.
    if (dash.guests.isEmpty && dash.taken.isEmpty) {
      if (dash.referredUsers.isEmpty) {
        return ListView(
          // Le contenu file sous la barre d'onglets en verre.
          padding: _listPadding(context),
          children: [
            const SizedBox(height: 80),
            Center(
              child: EmptyState(
                icon: Icons.people_outline,
                title: cp.noGuests,
              ),
            ),
          ],
        );
      }
      return ListView(
        // Le contenu file sous la barre d'onglets en verre.
        padding: _listPadding(context),
        children: [
          _PartialBanner(cp: cp),
          const SizedBox(height: AppSpacing.md),
          ...dash.referredUsers.map((u) => _ReferredRow(user: u, cp: cp)),
        ],
      );
    }

    int count(String f) => dash.guests.where((g) => _match(f, g)).length;

    // Build the filter set: "Tous" + "Présents" always; the granular states
    // (Approuvés / En attente / Annulés) only when they have guests.
    final chips = <(String key, String label)>[
      ('all', cp.filterAll(count('all'))),
      ('present', cp.filterAttended(count('present'))),
    ];
    if (count('approved') > 0) {
      chips.add(('approved', cp.filterApproved(count('approved'))));
    }
    if (count('pending') > 0) {
      chips.add(('pending', cp.filterPending(count('pending'))));
    }
    if (count('cancelled') > 0) {
      chips.add(('cancelled', cp.filterCancelled(count('cancelled'))));
    }
    // Réservés avec son lien pour un autre chargé public : à part, ils ne
    // sont pas dans « Tous » — ce ne sont pas ses invités.
    if (dash.taken.isNotEmpty) {
      chips.add(('taken', cp.filterTaken(dash.taken.length)));
    }

    final guests = _filter == 'taken'
        ? const <CpGuest>[]
        : dash.guests.where((g) => _match(_filter, g)).toList();

    return ListView(
      // Le contenu file sous la barre d'onglets en verre.
      padding: _listPadding(context),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in chips) ...[
                _FilterChip(
                  label: c.$2,
                  selected: _filter == c.$1,
                  onTap: () => setState(() => _filter = c.$1),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_filter == 'taken') ...[
          Text(cp.takenExplanation,
              style: AppTypography.bodySmall
                  .copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: AppSpacing.md),
          ...dash.taken.map((g) => _TakenTile(guest: g, cp: cp)),
        ] else
          ...guests.map((g) => _GuestTile(guest: g, cp: cp)),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

/// Quelqu'un qui a réservé avec son lien, mais pour un autre chargé public :
/// à qui il compte, à la place du gain et du bouton WhatsApp.
class _TakenTile extends StatelessWidget {
  final CpTakenGuest guest;
  final ChargePublicCopy cp;
  const _TakenTile({required this.guest, required this.cp});

  @override
  Widget build(BuildContext context) {
    final initials =
        guest.name.trim().isNotEmpty ? guest.name.trim()[0].toUpperCase() : '?';
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // La carte de l'espace public : même surface, même rayon, même ombre.
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.border,
            backgroundImage:
                guest.avatarUrl != null ? NetworkImage(guest.avatarUrl!) : null,
            child: guest.avatarUrl == null
                ? Text(initials,
                    style: AppTypography.labelMedium
                        .copyWith(color: AppColors.textSecondary))
                : null,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(guest.name,
                    style: AppTypography.bodyMedium
                        .copyWith(fontWeight: FontWeight.w500)),
                Text(
                    '${guest.show}${guest.date != null ? ' · ${guest.date}' : ''}',
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.textMuted)),
              ],
            ),
          ),
          if (guest.owner != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  cp.takenBy(guest.owner!),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTypography.labelSmall.copyWith(
                      color: AppColors.warningDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 11),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuestTile extends StatelessWidget {
  final CpGuest guest;
  final ChargePublicCopy cp;
  const _GuestTile({required this.guest, required this.cp});

  /// « 📞 Contacté 2× · dernier : 21/10 18:40 · Confirmé », ou « Pas encore
  /// contacté ». Rien pour un invité venu ou parti : l'appel ne sert plus.
  String? _contactLine(BuildContext context) {
    final contact = guest.contact;
    if (contact == null) return null;
    if (!contact.contacted) {
      return guest.attended || guest.left ? null : cp.notContacted;
    }
    final last = contact.lastAt;
    return cp.contacted(
      contact.times,
      last == null ? null : DateFormat('dd/MM HH:mm').format(last),
      contact.lastOutcome(
          arabic: Directionality.of(context) == TextDirection.rtl),
    );
  }

  Future<void> _whatsapp(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse('https://wa.me/$digits');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final initials =
        guest.name.trim().isNotEmpty ? guest.name.trim()[0].toUpperCase() : '?';
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // La carte de l'espace public : même surface, même rayon, même ombre.
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
            backgroundImage:
                guest.avatarUrl != null ? NetworkImage(guest.avatarUrl!) : null,
            child: guest.avatarUrl == null
                ? Text(initials,
                    style: AppTypography.labelMedium
                        .copyWith(color: AppColors.secondaryDark))
                : null,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(guest.name,
                    style: AppTypography.bodyMedium
                        .copyWith(fontWeight: FontWeight.w500)),
                Text(
                    '${guest.show}${guest.date != null ? ' · ${guest.date}' : ''}',
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.textMuted)),
                if (_contactLine(context) case final line?) ...[
                  const SizedBox(height: 2),
                  Text(line,
                      style: AppTypography.labelSmall.copyWith(
                          color: guest.contact!.contacted
                              ? AppColors.textSecondary
                              : AppColors.textMuted)),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _StatusChip(
                  label: guest.left
                      ? cp.statusLeft
                      : _statusLabel(cp, guest.attended, guest.resStatus),
                  statusKey: guest.left
                      ? 'rejected'
                      : guest.attended
                          ? 'checked_in'
                          : (guest.resStatus ?? 'pending_review')),
              const SizedBox(height: 4),
              // Parti avant la fin : rien pour le chargé public, et on le dit.
              if (guest.left)
                Text(cp.money(0),
                    style: AppTypography.labelSmall.copyWith(
                        color: AppColors.errorDark,
                        fontWeight: FontWeight.w600))
              else if (guest.attended && guest.amount != null)
                Text(cp.gain(guest.amount!),
                    style: AppTypography.labelSmall.copyWith(
                        color: AppColors.successDark,
                        fontWeight: FontWeight.w600))
              else if (guest.phone != null)
                GestureDetector(
                  onTap: () => _whatsapp(guest.phone!),
                  child: const Icon(Icons.chat_outlined,
                      size: 18, color: AppColors.success),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;

  /// Reservation status key (checked_in / approved / contacting /
  /// pending_review / rejected / cancelled / expired) — drives the color.
  final String statusKey;

  const _StatusChip({required this.label, required this.statusKey});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.getStatusBackgroundColor(statusKey),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.getStatusForegroundColor(statusKey),
          fontSize: 11,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Gains
// ─────────────────────────────────────────────

class _GainsTab extends StatelessWidget {
  final CpDashboard dash;
  final ChargePublicCopy cp;
  const _GainsTab({required this.dash, required this.cp});

  @override
  Widget build(BuildContext context) {
    final s = dash.stats;
    return ListView(
      // Le contenu file sous la barre d'onglets en verre.
      padding: _listPadding(context),
      children: [
        const WafacashNewsBanner(),
        _BalanceCard(stats: s, cp: cp),
        // Retirer ce solde, juste sous lui. Invisible s'il n'y a rien à retirer
        // et que le staff n'a pas ouvert les retraits Wafacash.
        Consumer(
          builder: (_, ref, __) => WafacashSection(
            onChanged: () => ref.invalidate(cpDashboardProvider),
          ),
        ),
        // Superviseur ou chauffeur de salle : sa paie du staff est déjà dans
        // ce solde ; le détail par épisode est dans « Ma paie ».
        Consumer(builder: (context, ref, __) {
          final user = ref.watch(loginAuthStateProvider).user;
          if (user == null || !user.staffPay) return const SizedBox.shrink();
          final c = ref.watch(stringsProvider).staffPay;
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => context.push(Routes.staffPay),
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: Text(c.gainsLink),
              ),
            ),
          );
        }),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
                child: _GainStat(
                    value: cp.money(s.earnings),
                    label: cp.totalEarned,
                    color: AppColors.successDark)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
                child: _GainStat(
                    value: cp.money(s.paid),
                    label: cp.alreadyPaid,
                    color: AppColors.textSecondary)),
          ],
        ),
        if (dash.byShow.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _SectionHeader(title: cp.earningsByShow),
          const SizedBox(height: AppSpacing.sm),
          ...dash.byShow.map((r) => _ShowRow(row: r, cp: cp)),
        ],
        // L'historique de son argent : gains, retraits et retenues, chacune
        // avec sa raison. Les paiements seuls tant que le serveur ne l'a pas.
        const CpRecentMoves(limit: 5),
        Consumer(builder: (context, ref, __) {
          final history = ref.watch(cpRecentMovesProvider);
          if (!history.hasError || dash.payments.isEmpty) {
            return const SizedBox.shrink();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xl),
              _SectionHeader(title: cp.paymentHistory),
              const SizedBox(height: AppSpacing.sm),
              ...dash.payments.map((p) => _PaymentRow(payment: p, cp: cp)),
            ],
          );
        }),
        if (dash.isPartial) ...[
          const SizedBox(height: AppSpacing.xl),
          _PartialBanner(cp: cp),
        ],
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

class _GainStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _GainStat(
      {required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // La carte de l'espace public : même surface, même rayon, même ombre.
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppTypography.h3.copyWith(color: color)),
          Text(label,
              style: AppTypography.labelSmall
                  .copyWith(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final CpPayment payment;
  final ChargePublicCopy cp;
  const _PaymentRow({required this.payment, required this.cp});

  @override
  Widget build(BuildContext context) {
    final date = payment.paidAt;
    final dateStr = date != null
        ? '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'
        : '';
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // La carte de l'espace public : même surface, même rayon, même ombre.
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          const Icon(Icons.payments_outlined,
              size: 20, color: AppColors.success),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    payment.note?.isNotEmpty == true
                        ? payment.note!
                        : cp.payment,
                    style: AppTypography.bodyMedium),
                if (dateStr.isNotEmpty)
                  Text(dateStr,
                      style: AppTypography.labelSmall
                          .copyWith(color: AppColors.textMuted)),
              ],
            ),
          ),
          Text(cp.money(payment.amount),
              style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.successDark, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Shared bits
// ─────────────────────────────────────────────

class _ShowRow extends StatelessWidget {
  final CpShowRow row;
  final ChargePublicCopy cp;
  const _ShowRow({required this.row, required this.cp});

  @override
  Widget build(BuildContext context) {
    // Tappable only when there is something to open. On an older server the
    // row has no breakdown, and a tap that opens an empty sheet is worse than
    // no tap.
    final canOpen = row.hasEpisodes;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: canOpen ? () => _showEpisodeBreakdown(context, row, cp) : null,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.showTitle,
                          style: AppTypography.bodyMedium
                              .copyWith(fontWeight: FontWeight.w500)),
                      Text(cp.invitedAttended(row.invited, row.attended),
                          style: AppTypography.labelSmall
                              .copyWith(color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Text(cp.money(row.earnings),
                    style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.successDark,
                        fontWeight: FontWeight.w600)),
                // The only visual cue that the row opens. Flips in Arabic.
                if (canOpen) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Icon(Icons.chevron_right,
                      size: 20, color: AppColors.textMuted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _showEpisodeBreakdown(
  BuildContext context,
  CpShowRow row,
  ChargePublicCopy cp,
) {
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
    builder: (_) => CpEpisodeBreakdownSheet(row: row, cp: cp),
  );
}

/// What each recording of one show brought in.
///
/// The show total sits on top and matches the row that was tapped — the
/// episodes below are built with the same rule on the server, so they always
/// add up to it.
@visibleForTesting // public only so a widget test can open it without a charge public login
class CpEpisodeBreakdownSheet extends StatelessWidget {
  const CpEpisodeBreakdownSheet(
      {super.key, required this.row, required this.cp});

  final CpShowRow row;
  final ChargePublicCopy cp;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.8;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.showTitle,
                            style: AppTypography.h3
                                .copyWith(color: AppColors.textPrimary)),
                        const SizedBox(height: 2),
                        Text(
                          '${cp.episodeCount(row.episodes.length)} · '
                          '${cp.invitedAttended(row.invited, row.attended)}',
                          style: AppTypography.bodySmall
                              .copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(cp.money(row.earnings),
                          style: AppTypography.h3
                              .copyWith(color: AppColors.successDark)),
                      Text(cp.episodeTotal,
                          style: AppTypography.labelSmall
                              .copyWith(color: AppColors.textMuted)),
                    ],
                  ),
                ],
              ),
            ),
            // Only when there is something to open: an older server sends no
            // names, and a hint that leads nowhere is worse than none.
            if (row.episodes.any((e) => e.hasGuests))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Text(cp.episodeTapHint,
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.textMuted)),
              ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
                itemCount: row.episodes.length,
                itemBuilder: (_, i) => _EpisodeRow(
                    episode: row.episodes[i], showTitle: row.showTitle, cp: cp),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One recording: its date and figures and, once tapped, the guests behind the
/// money — each with what they brought in.
class _EpisodeRow extends StatefulWidget {
  const _EpisodeRow({
    required this.episode,
    required this.showTitle,
    required this.cp,
  });

  final CpEpisodeRow episode;
  final String showTitle;
  final ChargePublicCopy cp;

  @override
  State<_EpisodeRow> createState() => _EpisodeRowState();
}

class _EpisodeRowState extends State<_EpisodeRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final episode = widget.episode;
    final cp = widget.cp;
    final date = episode.startsAt;
    // An episode title only helps when it says something the show title and
    // the date do not.
    final title = episode.title;
    final showsTitle =
        title != null && title.isNotEmpty && title != widget.showTitle;
    final earned = episode.earnings > 0;
    // Opens only when the server sent the names; an older one does not.
    final canOpen = episode.hasGuests;
    final isPast = date != null && date.isBefore(DateTime.now());

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.backgroundWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: _open
                ? AppColors.secondary.withValues(alpha: 0.4)
                : AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          children: [
            InkWell(
              onTap: canOpen ? () => setState(() => _open = !_open) : null,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.event_outlined,
                          size: 18, color: AppColors.accentInk),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            date != null
                                ? DateFormat('dd/MM/yyyy · HH:mm').format(date)
                                : cp.episodeUndated,
                            style: AppTypography.bodyMedium
                                .copyWith(fontWeight: FontWeight.w500),
                          ),
                          if (showsTitle)
                            Text(title,
                                style: AppTypography.labelSmall
                                    .copyWith(color: AppColors.textMuted)),
                          Text(
                              cp.invitedAttended(
                                  episode.invited, episode.attended),
                              style: AppTypography.labelSmall
                                  .copyWith(color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    // A night that paid nothing is shown muted rather than
                    // hidden: the charge public brought people, and should see
                    // that it was counted.
                    Text(cp.money(episode.earnings),
                        style: AppTypography.bodyMedium.copyWith(
                            color: earned
                                ? AppColors.successDark
                                : AppColors.textMuted,
                            fontWeight: FontWeight.w600)),
                    if (canOpen) ...[
                      const SizedBox(width: AppSpacing.xs),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(Icons.expand_more,
                            size: 20, color: AppColors.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: _open
                  ? Column(
                      children: [
                        Divider(
                            height: 1, thickness: 1, color: AppColors.border),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs),
                          child: Column(
                            children: [
                              for (final guest in episode.guests)
                                _EpisodeGuestLine(
                                    guest: guest, cp: cp, isPast: isPast),
                            ],
                          ),
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// A name, and what that person brought in that night.
class _EpisodeGuestLine extends StatelessWidget {
  const _EpisodeGuestLine({
    required this.guest,
    required this.cp,
    required this.isPast,
  });

  final CpEpisodeGuest guest;
  final ChargePublicCopy cp;

  /// The recording is over: someone approved who did not come is absent, not
  /// "approved".
  final bool isPast;

  static const _closedStatuses = {'cancelled', 'rejected', 'expired'};

  @override
  Widget build(BuildContext context) {
    final name = guest.name.trim();
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final avatar = guest.avatarUrl;
    final trailing = guest.attended
        ? cp.gain(guest.amount ?? 0)
        : (isPast && !_closedStatuses.contains(guest.resStatus)
            ? cp.statusAbsent
            : _statusLabel(cp, false, guest.resStatus));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.secondary.withValues(alpha: 0.12),
            foregroundImage: avatar != null ? NetworkImage(avatar) : null,
            onForegroundImageError: avatar != null ? (_, __) {} : null,
            child: Text(initial,
                style: AppTypography.labelSmall.copyWith(
                    color: AppColors.accentInk, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              name.isEmpty ? '—' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                  color: guest.attended
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                  fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            trailing,
            style: AppTypography.bodySmall.copyWith(
                color: guest.attended
                    ? AppColors.successDark
                    : AppColors.textMuted,
                fontWeight: guest.attended ? FontWeight.w600 : FontWeight.w400),
          ),
        ],
      ),
    );
  }
}

class _ReferredRow extends StatelessWidget {
  final CpReferredUser user;
  final ChargePublicCopy cp;
  const _ReferredRow({required this.user, required this.cp});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        // La carte de l'espace public : même surface, même rayon, même ombre.
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name,
                    style: AppTypography.bodyMedium
                        .copyWith(fontWeight: FontWeight.w500)),
                Text(cp.visitsCount(user.visits),
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.textMuted)),
              ],
            ),
          ),
          Text(cp.money(user.totalEarned),
              style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.successDark, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _SectionHeader({required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: AppTypography.h4.copyWith(fontWeight: FontWeight.w600)),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Text(actionLabel!,
                style: AppTypography.labelSmall
                    .copyWith(color: AppColors.primary)),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.secondary : AppColors.backgroundWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppColors.secondary : AppColors.border),
        ),
        child: Text(label,
            style: AppTypography.labelSmall.copyWith(
                color: selected ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w500)),
      ),
    );
  }
}

class _PartialBanner extends StatelessWidget {
  final ChargePublicCopy cp;
  const _PartialBanner({required this.cp});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.warning),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              cp.detailSoon,
              style:
                  AppTypography.labelSmall.copyWith(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}

class _CpSkeleton extends StatelessWidget {
  const _CpSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          SkeletonLoader.card(height: 120),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: SkeletonLoader.card(height: 70)),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: SkeletonLoader.card(height: 70)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SkeletonLoader.card(height: 70),
        ],
      ),
    );
  }
}
