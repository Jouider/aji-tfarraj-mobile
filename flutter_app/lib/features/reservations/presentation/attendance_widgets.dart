import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:aji_tfarraj/app/copywriting/attendance_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:aji_tfarraj/features/reservations/data/reservations_repository.dart';
import 'package:aji_tfarraj/features/reservations/domain/attendance.dart';
import 'package:aji_tfarraj/features/reservations/domain/reservation.dart';
import 'package:aji_tfarraj/features/tickets/domain/ticket.dart';
import 'package:aji_tfarraj/features/reservations/presentation/give_back_sheet.dart';
import 'package:aji_tfarraj/features/tickets/data/ticket_repository.dart';

/// What the attendance card asks, if anything.
enum AttendancePrompt {
  /// A confirmed seat, the day before or on the day: « Je viens / Je ne viens
  /// plus ».
  ask,

  /// They already said « Je viens ».
  confirmed,

  /// On the waiting list, a seat was freed and offered to them.
  offered,

  /// On the waiting list, on the day, without an offer: they can still say
  /// they can come.
  dayOf;

  /// Null: nothing to ask or say (too early, an older server, a final
  /// status…). The server decides when « Je viens » can be said.
  static AttendancePrompt? of({
    required ReservationAttendance? attendance,
    required bool approved,
    required bool waitlisted,
  }) {
    final a = attendance;
    if (a == null) return null;
    if (approved) {
      if (a.isConfirmed) return confirmed;
      return a.canConfirm ? ask : null;
    }
    if (waitlisted && a.canConfirm) return a.seatOffered ? offered : dayOf;
    return null;
  }
}

/// What to ask on a reservation, if anything.
AttendancePrompt? attendancePromptFor(Reservation r) => AttendancePrompt.of(
      attendance: r.attendance,
      approved: r.status == 'approved' && !(r.ticket?.isCheckedIn ?? false),
      waitlisted: r.onWaitlist,
    );

/// What to ask on a ticket, if anything: only while it can still be given
/// back (not scanned, recording not started).
AttendancePrompt? attendancePromptForTicket(Ticket t, DateTime now) =>
    t.canFreeSeatAt(now) && t.reservationInfo?.status == 'approved'
        ? AttendancePrompt.of(
            attendance: t.attendance,
            approved: true,
            waitlisted: false,
          )
        : null;

/// « Demain à 20:00 », « Aujourd'hui à 20:00 » or « Le 12/12 à 20:00 », in
/// the phone's time. Null without a date.
String? attendanceWhen(AttendanceCopy copy, DateTime? start, DateTime now) {
  if (start == null) return null;
  final s = start.toLocal();
  final n = now.toLocal();
  final time = DateFormat('HH:mm').format(s);
  final day = DateTime(s.year, s.month, s.day);
  final today = DateTime(n.year, n.month, n.day);
  final days = day.difference(today).inDays;
  if (days == 0) return copy.today(time);
  if (days == 1) return copy.tomorrow(time);
  return copy.onDay(DateFormat('d/M').format(s), time);
}

/// What to tell someone whose « Je viens » did not go through.
String attendanceError(AttendanceCopy copy, Object error) {
  if (error is ApiException) {
    switch (error.code) {
      case 'CONFIRMATION_NOT_OPEN':
        return copy.errorNotOpen;
      case 'RECORDING_STARTED':
        return copy.errorStarted;
      case 'RESERVATION_NOT_CONFIRMABLE':
        return copy.errorNotConfirmable;
    }
    if (error.isValidationError) return copy.errorNotConfirmable;
  }
  return copy.errorGeneric;
}

/// « Je viens / Je ne viens plus », on « Ma réservation », on the ticket and in
/// the list. « Je viens » confirms (or takes an offered seat); « Je ne viens
/// plus » gives the seat back, and it goes to the waiting list at once.
class AttendanceCard extends ConsumerStatefulWidget {
  const AttendanceCard({
    super.key,
    required this.reservationId,
    required this.prompt,
    required this.startsAt,
    required this.now,
    this.shuttle,
    this.canFreeSeat = false,
    this.margin = EdgeInsets.zero,
  });

  final int reservationId;
  final AttendancePrompt prompt;
  final DateTime? startsAt;
  final DateTime now;

  /// Shown under the question when given.
  final ShuttleInfo? shuttle;

  /// « Je ne viens plus » on a confirmed presence: until the recording
  /// starts.
  final bool canFreeSeat;
  final EdgeInsetsGeometry margin;

  @override
  ConsumerState<AttendanceCard> createState() => _AttendanceCardState();
}

class _AttendanceCardState extends ConsumerState<AttendanceCard> {
  bool _busy = false;
  String? _error;

  Future<void> _sayComing() async {
    final copy = ref.read(stringsProvider).attendance;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final offered = widget.prompt == AttendancePrompt.offered ||
        widget.prompt == AttendancePrompt.dayOf;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(myReservationsProvider.notifier)
          .confirmComing(widget.reservationId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = attendanceError(copy, e);
      });
      return;
    }
    // The reservation and the ticket are read again where they are open.
    ref.invalidate(reservationDetailProvider(widget.reservationId));
    unawaited(ref.read(myTicketsProvider.notifier).refresh());
    if (mounted) setState(() => _busy = false);

    messenger?.showSnackBar(SnackBar(
      content: Text(
        offered ? copy.offeredDone : copy.confirmedDone,
        style: AppTypography.bodyMedium.copyWith(color: Colors.white),
      ),
      backgroundColor: AppColors.successDark,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
    ));
  }

  Future<void> _sayNotComing() => giveBackPlace(
        context,
        ref,
        reservationId: widget.reservationId,
        confirmedSeat: true,
      );

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(stringsProvider).attendance;
    final isAr = ref.watch(isRtlProvider);
    final when = attendanceWhen(copy, widget.startsAt, widget.now);
    final prompt = widget.prompt;

    final (IconData icon, Color tint, Color ink) = switch (prompt) {
      AttendancePrompt.confirmed => (
          Icons.check_circle_rounded,
          AppColors.success,
          AppColors.successDark,
        ),
      AttendancePrompt.offered || AttendancePrompt.dayOf => (
          Icons.event_seat_rounded,
          AppColors.secondary,
          AppColors.accentInk,
        ),
      AttendancePrompt.ask => (
          Icons.help_outline_rounded,
          AppColors.secondary,
          AppColors.accentInk,
        ),
    };

    final title = switch (prompt) {
      AttendancePrompt.ask => copy.askTitle(when),
      AttendancePrompt.confirmed => copy.confirmedTitle(when),
      AttendancePrompt.offered => copy.offeredTitle,
      AttendancePrompt.dayOf => copy.dayOfTitle,
    };
    final body = switch (prompt) {
      AttendancePrompt.ask => copy.askBody,
      AttendancePrompt.confirmed => copy.confirmedBody,
      AttendancePrompt.offered =>
        when == null ? copy.offeredBody : '$when. ${copy.offeredBody}',
      AttendancePrompt.dayOf => copy.dayOfBody,
    };

    final yesButton = FilledButton.icon(
      key: const ValueKey('attendance-yes'),
      onPressed: _busy ? null : _sayComing,
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2.2, color: Colors.white),
            )
          : const Icon(Icons.check_rounded, size: 20),
      label: Text(copy.yes, style: AppTypography.buttonLarge),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.successDark,
        disabledBackgroundColor: AppColors.successDark.withValues(alpha: 0.6),
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
    );

    final noButton = OutlinedButton(
      key: const ValueKey('attendance-no'),
      onPressed: _busy ? null : _sayNotComing,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.errorDark,
        side: BorderSide(color: AppColors.errorDark.withValues(alpha: 0.5)),
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
      child: Text(
        copy.no,
        textAlign: TextAlign.center,
        style: AppTypography.buttonLarge.copyWith(color: AppColors.errorDark),
      ),
    );

    return Container(
      margin: widget.margin,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tint.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 22, color: ink),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (widget.shuttle != null) ...[
            const SizedBox(height: AppSpacing.md),
            ShuttleLines(shuttle: widget.shuttle!, isAr: isAr, copy: copy),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Text(
                _error!,
                style: AppTypography.bodySmall
                    .copyWith(color: AppColors.errorDark),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          switch (prompt) {
            // Side by side on a phone; each on its own line when the text is
            // big, rather than overflowing.
            AttendancePrompt.ask => LayoutBuilder(
                builder: (context, box) {
                  final scale = MediaQuery.textScalerOf(context).scale(1);
                  if (box.maxWidth < 300 || scale > 1.3) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        yesButton,
                        const SizedBox(height: AppSpacing.sm),
                        noButton,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: yesButton),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: noButton),
                    ],
                  );
                },
              ),
            AttendancePrompt.confirmed => widget.canFreeSeat
                ? Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      key: const ValueKey('attendance-no'),
                      onPressed: _sayNotComing,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.errorDark,
                        minimumSize: const Size(0, 44),
                      ),
                      child: Text(
                        copy.no,
                        style: AppTypography.labelLarge.copyWith(
                          color: AppColors.errorDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
            AttendancePrompt.offered || AttendancePrompt.dayOf => yesButton,
          },
        ],
      ),
    );
  }
}

/// The shuttle: where and when it leaves, and the stop on the way back.
class ShuttleLines extends StatelessWidget {
  const ShuttleLines({
    super.key,
    required this.shuttle,
    required this.isAr,
    required this.copy,
  });

  final ShuttleInfo shuttle;
  final bool isAr;
  final AttendanceCopy copy;

  @override
  Widget build(BuildContext context) {
    final lines = <String>[
      if (shuttle.hasPickup)
        shuttle.pickupAt != null
            ? copy.pickupAt(
                DateFormat('HH:mm').format(shuttle.pickupAt!.toLocal()),
                shuttle.pickupName(isAr)!,
              )
            : copy.pickupFrom(shuttle.pickupName(isAr)!),
      if (shuttle.hasReturn) copy.returnTo(shuttle.returnName(isAr)!),
    ];
    if (lines.isEmpty) return const SizedBox.shrink();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.directions_bus_rounded,
            size: 18, color: AppColors.accentInk),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                copy.shuttleTitle,
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    line,
                    style: AppTypography.bodySmall
                        .copyWith(color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Reduced priority after absences without notice, and what coming earns.
///
/// With [onlyWhenReduced], nothing unless the priority is reduced (the
/// reservations list). Otherwise (the points screen), the presence bonus is
/// always said, with the absences that count so far.
class ReliabilityBanner extends ConsumerWidget {
  const ReliabilityBanner({
    super.key,
    this.onlyWhenReduced = false,
    this.margin = EdgeInsets.zero,
  });

  final bool onlyWhenReduced;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(loginAuthStateProvider).user?.reliability;
    if (r == null) return const SizedBox.shrink();
    final copy = ref.watch(stringsProvider).attendance;

    if (r.priorityReduced) {
      return Container(
        key: const ValueKey('priority-reduced'),
        margin: margin,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.errorLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.arrow_circle_down_rounded,
                size: 20, color: AppColors.errorDark),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.reducedTitle,
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.errorDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    copy.reducedBody(
                        r.absences > 0 ? r.absences : r.absencesLimit),
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  if (r.presenceBonus > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      copy.presenceBonus(r.presenceBonus),
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.successDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (onlyWhenReduced || r.presenceBonus <= 0) {
      return const SizedBox.shrink();
    }

    return Container(
      key: const ValueKey('presence-bonus'),
      margin: margin,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: AppColors.successLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.stars_rounded,
              size: 20, color: AppColors.successDark),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  copy.presenceBonus(r.presenceBonus),
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (r.absences > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      copy.absencesSoFar(r.absences, r.absencesLimit),
                      style: AppTypography.bodySmall
                          .copyWith(color: AppColors.textSecondary),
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
