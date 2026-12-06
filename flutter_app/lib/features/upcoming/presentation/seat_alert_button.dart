import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/features/upcoming/data/seat_alerts.dart';

/// « M'alerter » sur un tournage complet : un toucher, et la personne reçoit
/// une notification quand une place se libère. Un second toucher la retire.
class SeatAlertButton extends ConsumerStatefulWidget {
  const SeatAlertButton({
    super.key,
    required this.episodeId,
    this.showId,
    this.onPhoto = false,
  });

  final int episodeId;
  final int? showId;

  /// Posé sur une affiche (la carte de l'accueil) : verre sombre et encre
  /// dorée, dans les deux thèmes — l'encre du thème clair s'y noierait.
  final bool onPhoto;

  @override
  ConsumerState<SeatAlertButton> createState() => _SeatAlertButtonState();
}

class _SeatAlertButtonState extends ConsumerState<SeatAlertButton> {
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() => _busy = true);
    final s = ref.read(stringsProvider);
    final copy = s.upcoming;
    final messenger = ScaffoldMessenger.maybeOf(context);
    String text;
    try {
      final on = await ref
          .read(seatAlertsProvider.notifier)
          .toggle(widget.episodeId, showId: widget.showId);
      text = on ? copy.alertOnToast : copy.alertOffToast;
    } on SeatAlertException catch (e) {
      text = switch (e.reason) {
        SeatAlertFailure.needsLogin => copy.alertNeedsLogin,
        SeatAlertFailure.unavailable => copy.alertUnavailable,
        SeatAlertFailure.other => e.apiError?.userMessage(s) ?? s.genericError,
      };
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(stringsProvider).upcoming;
    final on = ref.watch(seatAlertsProvider).contains(widget.episodeId);
    final photo = widget.onPhoto;
    final fg = on
        ? AppColors.onPrimary
        : (photo ? AppColors.accentInkOnPhoto : AppColors.accentInk);

    // Borné ici même : posé dans une colonne sans largeur (la fiche de
    // l'émission), le texte doit quand même pouvoir passer à la ligne.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 140),
      child: Semantics(
        button: true,
        toggled: on,
        label: on ? copy.alertOn : copy.alertMe,
        child: Material(
          color: on
              ? AppColors.primaryAction
              : (photo
                  ? AppColors.glassOnPhotoSolid
                  : AppColors.secondary.withValues(alpha: 0.12)),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _busy ? null : _toggle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: on
                    ? null
                    : Border.all(
                        color: AppColors.secondary.withValues(
                          alpha: photo ? 0.55 : 0.3,
                        ),
                      ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_busy)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: fg,
                      ),
                    )
                  else
                    Icon(
                      on
                          ? Icons.notifications_active
                          : Icons.notifications_none_outlined,
                      size: 16,
                      color: fg,
                    ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: ExcludeSemantics(
                      child: Text(
                        on ? copy.alertOn : copy.alertMe,
                        maxLines: 2,
                        style: AppTypography.labelSmall.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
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
