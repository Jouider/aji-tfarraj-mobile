import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aji_tfarraj/app/copywriting/reservation_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/reservations/data/reservations_repository.dart';
import 'package:aji_tfarraj/features/tickets/data/ticket_repository.dart';

/// Asks before giving a place back, then does it: a confirmed seat (its ticket
/// stops opening the door) or a pending request. True once the server agreed.
///
/// The sheet stays open while the request runs, with the reason inside it if
/// it did not go through: nothing happens silently behind a closed dialog.
Future<bool> giveBackPlace(
  BuildContext context,
  WidgetRef ref, {
  required int reservationId,
  required bool confirmedSeat,
}) async {
  final copy = ref.read(stringsProvider).reservation;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final done = await showModalBottomSheet<bool>(
        // Above the floating tab bar, not under it.
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: AppColors.surfaceOverlay,
        builder: (_) => GiveBackSheet(
          reservationId: reservationId,
          confirmedSeat: confirmedSeat,
        ),
      ) ??
      false;
  if (!done) return false;

  messenger?.showSnackBar(SnackBar(
    content: Text(
      confirmedSeat ? copy.freeSeatDone : copy.cancelRequestDone,
      style: AppTypography.bodyMedium.copyWith(color: Colors.white),
    ),
    backgroundColor: AppColors.successDark,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
    ),
  ));
  return true;
}

/// What to tell someone whose cancellation did not go through.
String giveBackError(ReservationCopy copy, Object error) {
  if (error is ApiException) {
    switch (error.code) {
      case 'RECORDING_STARTED':
        return copy.errorStarted;
      case 'RESERVATION_NOT_CANCELLABLE':
        return copy.errorNotCancellable;
    }
    // An older server says the same without a code.
    if (error.isValidationError) return copy.errorNotCancellable;
  }
  return copy.errorGeneric;
}

class GiveBackSheet extends ConsumerStatefulWidget {
  final int reservationId;
  final bool confirmedSeat;

  const GiveBackSheet({
    super.key,
    required this.reservationId,
    required this.confirmedSeat,
  });

  @override
  ConsumerState<GiveBackSheet> createState() => _GiveBackSheetState();
}

class _GiveBackSheetState extends ConsumerState<GiveBackSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    final copy = ref.read(stringsProvider).reservation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(myReservationsProvider.notifier)
          .cancelReservation(widget.reservationId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = giveBackError(copy, e);
      });
      return;
    }
    // The ticket leaves the screen and the offline copy; the reservation is
    // read again where it is open.
    unawaited(ref
        .read(myTicketsProvider.notifier)
        .forgetReservation(widget.reservationId));
    ref.invalidate(reservationDetailProvider(widget.reservationId));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(stringsProvider).reservation;
    final seat = widget.confirmedSeat;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                seat ? Icons.event_busy_rounded : Icons.close_rounded,
                size: 30,
                color: AppColors.errorDark,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            seat ? copy.freeSeatTitle : copy.cancelRequestTitle,
            textAlign: TextAlign.center,
            style: AppTypography.h3,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            seat ? copy.freeSeatBody : copy.cancelRequestBody,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium
                .copyWith(color: AppColors.textSecondary, height: 1.45),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall
                    .copyWith(color: AppColors.errorDark),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: _busy ? null : _confirm,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.errorDark,
              disabledBackgroundColor:
                  AppColors.errorDark.withValues(alpha: 0.6),
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
            ),
            child: _busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white),
                  )
                : Text(
                    seat ? copy.freeSeatConfirm : copy.cancelRequest,
                    style:
                        AppTypography.buttonLarge.copyWith(color: Colors.white),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: BorderSide(color: AppColors.border),
              minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
            ),
            child: Text(
              seat ? copy.freeSeatKeep : copy.cancelRequestKeep,
              style: AppTypography.buttonLarge
                  .copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
