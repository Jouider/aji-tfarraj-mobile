import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:aji_tfarraj/features/badges/domain/badge.dart';
import 'package:aji_tfarraj/features/loyalty/data/loyalty_repository.dart';

/// « Ma fidélité », sur l'accueil : les points, le niveau de présence, et ce
/// qu'il reste pour le niveau suivant. Un toucher ouvre la fidélité.
///
/// Elle était au fond du profil : personne ne voyait ses points monter.
/// Visible à chaque ouverture, elle donne une raison de revenir entre deux
/// tournages. Rien tant que ni les points ni le niveau ne sont connus (pas
/// connecté, ou premier chargement hors ligne).
class HomeLoyaltyCard extends ConsumerWidget {
  const HomeLoyaltyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(myPointsProvider).valueOrNull?.balance;
    final badge = ref.watch(loginAuthStateProvider).user?.badges?.attendance;
    if (balance == null && badge == null) return const SizedBox.shrink();
    return HomeLoyaltyCardView(balance: balance, badge: badge);
  }
}

/// La carte elle-même, sans fournisseurs : ce que les tests affichent.
class HomeLoyaltyCardView extends ConsumerWidget {
  const HomeLoyaltyCardView({super.key, this.balance, this.badge});

  final int? balance;
  final LevelBadge? badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final copy = s.loyaltyHome;
    final isAr = ref.watch(isRtlProvider);
    final b = badge;
    final accent = b?.color ?? AppColors.accentInk;

    final pointsText = balance == null
        ? null
        : copy.points(
            NumberFormat.decimalPattern(isAr ? 'ar' : 'fr').format(balance),
            balance!,
          );
    final String footer;
    if (b == null) {
      footer = copy.earnHint;
    } else if (b.isMax) {
      footer = s.badgeMaxReached;
    } else {
      footer = s.badgeRemainingAttendance(b.remaining);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, 0),
      child: Semantics(
        button: true,
        hint: copy.openHint,
        child: Material(
          color: AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.push(Routes.loyalty),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: AppShadows.card,
              ),
              child: Row(
                children: [
                  _Medal(emoji: b?.emoji, accent: accent),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          copy.title,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (pointsText != null)
                              Text(
                                pointsText,
                                style: AppTypography.h3.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            if (b != null) _LevelPill(badge: b, accent: accent),
                          ],
                        ),
                        if (b != null && !b.isMax) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: b.progress,
                              minHeight: 6,
                              backgroundColor: AppColors.border,
                              valueColor: AlwaysStoppedAnimation(accent),
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          footer,
                          style: AppTypography.labelSmall
                              .copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    isAr ? Icons.chevron_left : Icons.chevron_right,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelPill extends ConsumerWidget {
  const _LevelPill({required this.badge, required this.accent});
  final LevelBadge badge;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isRtlProvider);
    final label = badge.localizedLabel(isAr);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Text(
        label.isNotEmpty
            ? label
            : ref.watch(stringsProvider).badgeLevelShort(badge.level),
        style: AppTypography.labelSmall.copyWith(
          color: accent,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _Medal extends StatelessWidget {
  const _Medal({required this.emoji, required this.accent});
  final String? emoji;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accent.withValues(alpha: 0.14),
        border: Border.all(color: accent.withValues(alpha: 0.5), width: 1.5),
      ),
      child: emoji != null && emoji!.isNotEmpty
          ? Text(emoji!, style: const TextStyle(fontSize: 22))
          : Icon(Icons.star_rounded, color: accent, size: 26),
    );
  }
}
