import 'package:flutter/material.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';

/// BookingBottomBar — sticky recap + confirm CTA.
/// FIX: backgroundLight bg, top border token, uppercase recap label,
///      primary CTA button (active) vs border bg (disabled).
class BookingBottomBar extends StatelessWidget {
  final bool isLoading;
  final bool isSoldOut;

  /// Toutes les conditions de confirmation réunies, pas seulement la case
  /// cochée : depuis que le choix du retour est obligatoire, il y en a deux.
  /// Le nom d'avant — `agreedToTerms` — aurait menti.
  final bool canConfirm;
  final VoidCallback onConfirm;
  final AppStrings s;

  /// La réservation ne peut pas passer, et l'écran l'a déjà expliqué : le
  /// bouton dit pourquoi au lieu de « Confirmer ». Avec [onUnblock], il mène
  /// à la sortie (compléter le profil, voir la réservation) ; sans, il reste
  /// grisé, comme « Complet ».
  final String? blockedLabel;
  final VoidCallback? onUnblock;

  const BookingBottomBar({
    super.key,
    required this.isLoading,
    required this.isSoldOut,
    required this.canConfirm,
    required this.onConfirm,
    required this.s,
    this.blockedLabel,
    this.onUnblock,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        // FIX: backgroundLight bg + top border token
        color: AppColors.backgroundLight,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      // Pas de SafeArea ici : la marge du bas au-dessus contient déjà l'inset,
      // et cet écran vit sous la barre d'onglets en verre — l'inset y vaut
      // l'encombrement de cette barre, pas les 34 points de l'indicateur
      // d'accueil. L'appliquer deux fois laissait 200 points de vide.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // FIX: Récapitulatif row — textMuted uppercase ls0.8 + primary seat icon
          Row(
            children: [
              Text(
                s.reserveSeatsRecap.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.info,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              const Icon(Icons.event_seat_outlined,
                  size: 16, color: AppColors.primary),
              const SizedBox(width: 5),
              Text(
                // FIX: textPrimary w700 16px
                '1 ${s.place}',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Confirm / sold-out button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: blockedLabel != null
                ? _BlockedButton(label: blockedLabel!, onPressed: onUnblock)
                : isSoldOut
                    ? _BlockedButton(label: s.reserveSeatsSoldOutCta)
                    : _ConfirmButton(
                        isLoading: isLoading,
                        isActive: canConfirm && !isLoading,
                        onConfirm: onConfirm,
                        s: s,
                      ),
          ),
        ],
      ),
    );
  }
}

// ── Confirm Button ────────────────────────────────────────────────────────────

class _ConfirmButton extends StatelessWidget {
  final bool isLoading;
  final bool isActive;
  final VoidCallback onConfirm;
  final AppStrings s;

  const _ConfirmButton({
    required this.isLoading,
    required this.isActive,
    required this.onConfirm,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: isActive
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              // FIX: Active shadow — primary 30% blur 12 y4
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.30),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            )
          : null,
      child: ElevatedButton(
        onPressed: (isLoading || !isActive) ? null : onConfirm,
        style: ElevatedButton.styleFrom(
          // FIX: Active → primary bg, white text; Disabled → border bg, textMuted
          backgroundColor: AppColors.primaryAction,
          disabledBackgroundColor: AppColors.border,
          foregroundColor: AppColors.onPrimary,
          disabledForegroundColor: AppColors.textMuted,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.onPrimary,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // FIX: Ticket icon white size 18
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 18,
                    color: isActive ? Colors.white : AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  // FIX: white w700 16px when active
                  Text(
                    s.reserveSeatsConfirm,
                    style: TextStyle(
                      color: isActive ? Colors.white : AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ── Blocked Button ────────────────────────────────────────────────────────────

/// « Complet », « Réservé aux 18 ans et plus »… grisé ; ou la sortie du
/// blocage quand il y en a une (« Compléter mon profil »), en contour pour ne
/// pas se faire passer pour la confirmation.
class _BlockedButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _BlockedButton({required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final active = onPressed != null;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: active ? AppColors.accentInk : AppColors.textMuted,
        disabledForegroundColor: AppColors.textMuted,
        side: BorderSide(
          color: active ? AppColors.primaryAction : AppColors.border,
          width: active ? 1.5 : 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: active ? AppColors.accentInk : AppColors.info,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    );
  }
}
