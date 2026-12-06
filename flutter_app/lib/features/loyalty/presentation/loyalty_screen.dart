import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/design_system/states.dart';
import 'package:aji_tfarraj/app/design_system/loaders.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/copywriting/attendance_copy.dart';
import 'package:aji_tfarraj/features/reservations/presentation/attendance_widgets.dart';
import 'package:aji_tfarraj/features/loyalty/data/loyalty_repository.dart';
import 'package:aji_tfarraj/features/loyalty/domain/points_summary.dart';
import 'package:aji_tfarraj/features/loyalty/presentation/widgets/points_total_card.dart';
import 'package:aji_tfarraj/features/loyalty/presentation/widgets/points_history_list.dart';
import 'package:aji_tfarraj/features/loyalty/presentation/widgets/watch_for_points_card.dart';
import 'package:aji_tfarraj/features/ads/data/ads_service.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/rewards/data/rewards_repository.dart';
import 'package:aji_tfarraj/features/rewards/presentation/widgets/reward_api_card.dart';
import 'package:aji_tfarraj/features/referral/data/referral_repository.dart';
import 'package:aji_tfarraj/features/tutorials/domain/tutorial.dart';
import 'package:aji_tfarraj/features/tutorials/presentation/tutorial_widgets.dart';
import 'package:aji_tfarraj/features/wheel/data/wheel_repository.dart';
import 'package:aji_tfarraj/features/wheel/presentation/wheel_entry_card.dart';

/// Main loyalty / fidelity screen
class LoyaltyScreen extends ConsumerStatefulWidget {
  const LoyaltyScreen({super.key});

  @override
  ConsumerState<LoyaltyScreen> createState() => _LoyaltyScreenState();
}

class _LoyaltyScreenState extends ConsumerState<LoyaltyScreen> {
  bool _showFullHistory = false;

  /// Une vidéo en cours : le bouton laisse la place à l'indicateur, et un
  /// deuxième appui n'ouvre pas une deuxième pub.
  bool _watching = false;

  @override
  void initState() {
    super.initState();
    // Le bonus présence et les absences viennent avec le profil.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(loginAuthStateProvider.notifier).refreshUser();
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final pointsAsync = ref.watch(myPointsProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(strings.loyaltyTitle, style: AppTypography.h3),
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        actions: const [TutorialHelpAction(topic: TutorialTopic.rewards)],
      ),
      body: pointsAsync.when(
        loading: () => _buildSkeleton(),
        error: (error, _) => ErrorState.generic(
          onRetry: () => ref.invalidate(myPointsProvider),
        ),
        data: (summary) => _buildContent(context, summary, strings),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, PointsSummary summary, dynamic strings) {
    final attendance =
        ref.watch(loginAuthStateProvider).user?.badges?.attendance;
    final locale = ref.watch(localeProvider);
    final wheelOpen = ref.watch(wheelProvider).valueOrNull?.playable ?? false;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(myPointsProvider);
        await ref.read(loginAuthStateProvider.notifier).refreshUser();
      },
      color: AppColors.accentInk,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // La première fois : comment les points se gagnent et s'échangent.
          const TutorialOfferBanner(topic: TutorialTopic.rewards),

          // ── Le solde et le niveau de présence, d'un seul bloc ──
          PointsHeroCard(
            balance: summary.balance,
            subtitle: strings.pointsSubtitle,
            badge: attendance,
          ),
          const SizedBox(height: AppSpacing.lg),
          // Ce que chaque présence rapporte en plus — et la priorité réduite
          // après deux absences, quand c'est le cas.
          const ReliabilityBanner(
            margin: EdgeInsets.only(bottom: AppSpacing.lg),
          ),

          // Ce qui rapporte des points tout de suite — titré seulement quand
          // il y a quelque chose dessous.
          if (wheelOpen || summary.adReward.canWatch)
            _SectionHeader(
              title: strings.loyaltyHome.earnMoreTitle,
              icon: Icons.bolt_rounded,
            ),
          if (wheelOpen || summary.adReward.canWatch)
            const SizedBox(height: AppSpacing.sm),

          // La roue de la chance, quand elle est ouverte.
          const WheelEntryCard(
            padding: EdgeInsets.only(bottom: AppSpacing.lg),
          ),

          // Regarder une vidéo pour des points — seulement si le serveur le
          // propose et qu'il en reste aujourd'hui.
          if (summary.adReward.canWatch) ...[
            WatchForPointsCard(
              status: summary.adReward,
              strings: strings,
              busy: _watching,
              onWatch: _watchForPoints,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          const SizedBox(height: AppSpacing.sm),

          // ── History section ──
          _SectionHeader(
            title: strings.history,
            icon: Icons.history_rounded,
            trailing: summary.history.length > 5 && !_showFullHistory
                ? TextButton(
                    onPressed: () => setState(() => _showFullHistory = true),
                    child: Text(
                      strings.seeAll,
                      style: AppTypography.labelMedium
                          .copyWith(color: AppColors.primary),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (summary.history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: EmptyState(
                icon: Icons.history,
                title: strings.noPointsYet,
              ),
            )
          else
            PointsHistoryList(
              entries: summary.history,
              isPreview: !_showFullHistory,
              labelForType: (type) => _labelForType(type, locale),
              localeTag: locale == AppLocale.fr ? 'fr' : 'ar',
              seeAllLabel: strings.seeAll,
              onSeeAll: () => setState(() => _showFullHistory = true),
            ),
          const SizedBox(height: AppSpacing.xl),

          // ── Referral section ──
          _ReferralSummaryCard(ref: ref, s: strings),
          const SizedBox(height: AppSpacing.xl),

          // ── Rewards section ──
          _SectionHeader(
            title: strings.rewards,
            icon: Icons.card_giftcard_rounded,
            trailing: TextButton(
              onPressed: () => context.push(Routes.rewards),
              child: Text(
                strings.seeAllRewards,
                style: AppTypography.labelMedium
                    .copyWith(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _RewardsPreview(),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  /// Ouvre la vidéo récompensée.
  ///
  /// Les points ne sont pas crédités ici : Google prévient le serveur de son
  /// côté, et c'est lui qui écrit la ligne. D'où la relecture du solde
  /// jusqu'à le voir bouger, plutôt qu'un total ajusté à l'écran qui
  /// mentirait si le rappel n'arrivait jamais. Le rappel arrive en général en
  /// quelques secondes, parfois en plus d'une minute : une seule relecture
  /// après trois secondes le manquait, et les points semblaient perdus.
  Future<void> _watchForPoints() async {
    final strings = ref.read(stringsProvider);
    final messenger = ScaffoldMessenger.of(context);
    final userId = ref.read(loginAuthStateProvider).user?.id;

    if (userId == null || _watching) return;

    setState(() => _watching = true);
    final earned =
        await ref.read(adsServiceProvider).showRewarded(userId: userId);
    if (!mounted) return;
    setState(() => _watching = false);

    messenger.showSnackBar(SnackBar(
      content: Text(
        earned ? strings.adRewardEarned : strings.adRewardUnavailable,
      ),
    ));

    if (!earned) return;

    final before = ref.read(myPointsProvider).valueOrNull?.balance;
    final repo = ref.read(loyaltyRepositoryProvider);
    // Environ une minute et demie, de plus en plus espacé.
    for (final seconds in const [3, 4, 5, 8, 10, 15, 20, 25]) {
      await Future<void>.delayed(Duration(seconds: seconds));
      if (!mounted) return;
      try {
        final fresh = await repo.fetchMyPoints();
        if (before == null || fresh.balance != before) break;
      } catch (_) {
        // Réseau : on relit au tour suivant.
      }
    }
    if (mounted) ref.invalidate(myPointsProvider);
  }

  /// Resolve a points entry type to a localized label
  String _labelForType(String type, AppLocale locale) {
    switch (type) {
      case 'attendance':
        return locale == AppLocale.fr ? 'Présence' : 'الحضور';
      // Its own line next to the presence, every time they come.
      case 'presence_bonus':
        return locale == AppLocale.fr
            ? const AttendanceCopyFr().presenceBonusHistory
            : const AttendanceCopyAr().presenceBonusHistory;
      case 'referral':
        return locale == AppLocale.fr ? 'Parrainage' : 'إحالة';
      case 'bonus':
        return locale == AppLocale.fr ? 'Bonus' : 'مكافأة';
      case 'charge_public_bonus':
        return locale == AppLocale.fr
            ? 'Bonus première venue'
            : 'مكافأة أول حضور';
      case 'redemption':
        return locale == AppLocale.fr ? 'Cadeau échangé' : 'هدية مستبدلة';
      // Left before the end of the recording: that evening's points go back.
      case 'attendance_revoked':
        return locale == AppLocale.fr
            ? 'Retrait — parti avant la fin'
            : 'سحب النقاط — خرج قبل النهاية';
      case 'ad_reward':
        return locale == AppLocale.fr ? 'Vidéo regardée' : 'فيديو متشاف';
      case 'referral_revoked':
        return locale == AppLocale.fr ? 'Parrainage retiré' : 'إحالة ملغاة';
      case 'wheel':
        return locale == AppLocale.fr ? 'Roue de la chance' : 'عجلة الحظ';
      default:
        return type;
    }
  }

  /// Skeleton loading state
  Widget _buildSkeleton() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          SkeletonLoader.card(height: 180),
          const SizedBox(height: AppSpacing.xl),
          SkeletonLoader.text(width: 120, height: 20),
          const SizedBox(height: AppSpacing.md),
          ...List.generate(
            3,
            (_) => const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.md),
              child: SkeletonLoader(width: double.infinity, height: 56),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SkeletonLoader.text(width: 120, height: 20),
          const SizedBox(height: AppSpacing.md),
          ...List.generate(
            3,
            (_) => const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.md),
              child: SkeletonLoader(width: double.infinity, height: 72),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows first 3 rewards from the API in preview mode (no collect button)
class _RewardsPreview extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewardsAsync = ref.watch(rewardsListProvider);

    return rewardsAsync.when(
      loading: () => Column(
        children: List.generate(
          2,
          (_) => const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.md),
            child: SkeletonLoader(width: double.infinity, height: 100),
          ),
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (rewards) {
        if (rewards.isEmpty) return const SizedBox.shrink();
        final preview = rewards.take(3).toList();
        return Column(
          children: [
            for (int i = 0; i < preview.length; i++) ...[
              RewardApiCard(reward: preview[i], previewMode: true),
              if (i < preview.length - 1) const SizedBox(height: AppSpacing.md),
            ],
          ],
        );
      },
    );
  }
}

/// Referral summary card shown in the Loyalty screen
class _ReferralSummaryCard extends StatelessWidget {
  final WidgetRef ref;
  final dynamic s;

  const _ReferralSummaryCard({required this.ref, required this.s});

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(myReferralStatsProvider);

    return statsAsync.when(
      loading: () => const SkeletonLoader(width: double.infinity, height: 100),
      error: (_, __) => const SizedBox.shrink(),
      data: (stats) => GestureDetector(
        onTap: () => context.push(Routes.referralStats),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.08),
                AppColors.secondary.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border:
                Border.all(color: AppColors.accentInk.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.people_outline,
                    color: AppColors.accentInk, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.referralTitle, style: AppTypography.h4),
                    const SizedBox(height: 2),
                    Text(
                      '${stats.totalInvited} ${s.referralTotalInvited} · ${stats.totalPoints} pts',
                      style: AppTypography.bodySmall
                          .copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small section header with optional trailing widget
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Widget? trailing;

  const _SectionHeader({required this.title, this.icon, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: AppColors.accentInk),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(child: Text(title, style: AppTypography.h4)),
        if (trailing != null) trailing!,
      ],
    );
  }
}
