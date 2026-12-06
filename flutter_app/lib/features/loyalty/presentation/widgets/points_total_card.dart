import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/features/badges/domain/badge.dart';
import 'package:aji_tfarraj/features/loyalty/presentation/widgets/loyalty_visuals.dart';

/// L'en-tête de la fidélité : le solde, et le niveau de présence avec ce
/// qu'il manque pour le suivant.
///
/// Il remplace un aplat orange où l'étoile et la phrase du bas étaient
/// écrites en sombre sur l'orange (illisibles), et une carte « niveau » à
/// part, juste dessous, qui répétait la même chose en gris. Tout tient
/// maintenant dans un seul bloc : le nombre compte jusqu'à sa valeur, la
/// médaille est dans un anneau qui se remplit, et toute l'encre est blanche.
class PointsHeroCard extends ConsumerWidget {
  const PointsHeroCard({
    super.key,
    required this.balance,
    required this.subtitle,
    this.badge,
  });

  final int balance;
  final String subtitle;

  /// Le niveau de présence ; sans lui, seulement le solde.
  final LevelBadge? badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final copy = s.loyaltyHome;
    final isAr = ref.watch(isRtlProvider);
    final number = NumberFormat.decimalPattern(isAr ? 'ar' : 'fr');
    final b = badge;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          // Pas l'orange clair : le blanc n'y tient que 2,6:1. Celui-ci
          // descend vers le rouge orangé de la charte (4,6:1 sous le texte).
          colors: [
            AppColors.primary,
            AppColors.primaryAction,
            AppColors.primaryDark,
          ],
          stops: [0, 0.5, 1],
        ),
        boxShadow: AppShadows.action,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Deux halos et une étoile en filigrane : de la matière, pas un
          // aplat.
          PositionedDirectional(
            top: -60,
            end: -40,
            child: _Halo(size: 190, alpha: 0.10),
          ),
          PositionedDirectional(
            bottom: -70,
            start: -30,
            child: _Halo(size: 170, alpha: 0.07),
          ),
          PositionedDirectional(
            top: 14,
            end: 16,
            child: Icon(
              Icons.auto_awesome,
              size: 30,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  copy.myPoints.toUpperCase(),
                  style: AppTypography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      CountUpText(
                        slot: 'loyalty-hero',
                        value: balance,
                        format: (v) => ltrNumber(number.format(v), rtl: isAr),
                        style: AppTypography.h1.copyWith(
                          fontSize: 54,
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        copy.pointsUnit(balance),
                        style: AppTypography.h4.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (b != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _LevelPanel(badge: b),
                ],
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        subtitle,
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Le niveau, en verre clair sur l'orange : la médaille dans son anneau, le
/// nom, les présences, la barre et ce qu'il reste.
class _LevelPanel extends ConsumerWidget {
  const _LevelPanel({required this.badge});
  final LevelBadge badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final isAr = ref.watch(isRtlProvider);
    final label = badge.localizedLabel(isAr);
    final remaining = badge.isMax
        ? s.badgeMaxReached
        : s.badgeRemainingAttendance(badge.remaining);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          LevelRing(
            badge: badge,
            accent: Colors.white,
            size: 56,
            track: Colors.white.withValues(alpha: 0.22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      label.isNotEmpty ? label : s.badgeLevelShort(badge.level),
                      style: AppTypography.h4.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        s.badgeLevelShort(badge.level),
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Text(
                      s.badgeAttendanceCount(badge.count),
                      style: AppTypography.labelSmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
                if (!badge.isMax) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: badge.progress,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  remaining,
                  style: AppTypography.labelSmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo({required this.size, required this.alpha});
  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alpha),
        ),
      );
}
