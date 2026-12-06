import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/motion.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:aji_tfarraj/features/badges/domain/badge.dart';
import 'package:aji_tfarraj/features/loyalty/data/loyalty_repository.dart';
import 'package:aji_tfarraj/features/loyalty/presentation/widgets/loyalty_visuals.dart';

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
///
/// Noire et dorée dans les deux thèmes, comme la roue de la chance : c'est
/// la carte « récompense » de l'accueil, elle doit se distinguer des listes.
/// Le niveau est un anneau qui se remplit autour de la médaille, et les
/// points comptent jusqu'à leur valeur.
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
    final accent = levelAccent(b);
    final number = NumberFormat.decimalPattern(isAr ? 'ar' : 'fr');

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
        child: Pressable(
          onTap: () => context.push(Routes.loyalty),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [
                  AppColors.premiumSurfaceRaised,
                  AppColors.premiumSurface,
                ],
              ),
              border: Border.all(color: AppColors.premiumBorder),
              boxShadow: AppShadows.premium,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                // Une étoile en filigrane, pour que la carte ne soit pas un
                // aplat.
                PositionedDirectional(
                  end: -14,
                  bottom: -30,
                  child: Icon(
                    Icons.auto_awesome,
                    size: 118,
                    color: AppColors.accentInkOnPhoto.withValues(alpha: 0.07),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      LevelRing(badge: b, accent: accent, size: 64),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    copy.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.accentInkOnPhoto,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                                if (b != null) ...[
                                  const SizedBox(width: 8),
                                  LevelPill(badge: b, accent: accent),
                                ],
                              ],
                            ),
                            if (balance != null) ...[
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: CountUpText(
                                  value: balance!,
                                  format: (v) => copy.points(
                                      ltrNumber(number.format(v), rtl: isAr),
                                      v),
                                  style: AppTypography.h2.copyWith(
                                    color: AppColors.inkOnPhoto,
                                    fontWeight: FontWeight.w900,
                                    height: 1.1,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            if (b != null && !b.isMax) ...[
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: b.progress,
                                  minHeight: 6,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.12),
                                  valueColor: AlwaysStoppedAnimation(accent),
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              footer,
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.inkOnPhotoMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.08),
                          border: Border.all(color: AppColors.premiumBorder),
                        ),
                        child: Icon(
                          // Se retourne tout seul en arabe : ne pas choisir la
                          // flèche selon la langue (elle pointait à l'envers).
                          Icons.chevron_right,
                          size: 20,
                          color: AppColors.accentInkOnPhoto,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
