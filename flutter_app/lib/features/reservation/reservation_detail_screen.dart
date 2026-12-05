import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:aji_tfarraj/app/copywriting/reservation_copy.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/design_system/loaders.dart';
import 'package:aji_tfarraj/features/reservations/data/reservations_repository.dart';
import 'package:aji_tfarraj/features/reservations/domain/reservation.dart';
import 'package:aji_tfarraj/features/reservations/presentation/attendance_widgets.dart';
import 'package:aji_tfarraj/features/reservations/presentation/give_back_sheet.dart';
import 'package:aji_tfarraj/features/reservations/presentation/reservation_status.dart';
import 'package:aji_tfarraj/features/reservations/presentation/waitlist_widgets.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';

/// The time the screen reads. A provider so tests can move it.
final reservationClockProvider =
    Provider<DateTime Function()>((ref) => DateTime.now);

/// « Ma réservation »: the show's poster with where the reservation stands on
/// it, the way from request to ticket, the practical facts, and what can be
/// done next — including giving the place back.
class ReservationDetailScreen extends ConsumerWidget {
  final String reservationId;

  const ReservationDetailScreen({super.key, required this.reservationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final id = int.parse(reservationId);
    final reservationAsync = ref.watch(reservationDetailProvider(id));

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text(
          s.resDetailAppBarTitle,
          style: AppTypography.h4.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              size: 20, color: AppColors.textPrimary),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(Routes.myReservations),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: reservationAsync.when(
        loading: () => const _DetailSkeleton(),
        error: (error, stack) => _ErrorView(
          message: error.toString(),
          retryLabel: s.resDetailRetry,
          onRetry: () => ref.refresh(reservationDetailProvider(id)),
        ),
        data: (reservation) => RefreshIndicator(
          color: AppColors.accentInk,
          onRefresh: () => ref.refresh(reservationDetailProvider(id).future),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            // The actions close this screen: without the clearance, they end
            // up behind the tab bar.
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xl + AppSpacing.navBarClearance(context),
            ),
            child: _DetailBody(
              reservation: reservation,
              now: ref.watch(reservationClockProvider)(),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  final Reservation reservation;
  final DateTime now;

  const _DetailBody({required this.reservation, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final isAr = ref.watch(isRtlProvider);
    final look = _StatusLook.of(reservation, s, isAr);
    final show = reservation.show;
    final prompt = attendancePromptFor(reservation);
    final shuttle = reservation.attendance?.shuttle;
    final approved = ReservationStatusHelper(reservation.status).isApproved;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (show != null) ...[
          _Hero(
            show: show,
            look: look,
            isAr: isAr,
            when: _whenLabel(s.reservation, show.startsAt, look.isActive),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _StatusPanel(reservation: reservation, look: look),
        // The day before: « Je viens / Je ne viens plus ». On the waiting
        // list: a seat offered.
        if (prompt != null) ...[
          const SizedBox(height: AppSpacing.md),
          AttendanceCard(
            reservationId: reservation.id,
            prompt: prompt,
            startsAt: show?.startsAt,
            now: now,
            shuttle: approved ? shuttle : null,
            canFreeSeat: reservation.canFreeSeatAt(now),
          ),
        ],
        if (show != null) ...[
          const SizedBox(height: AppSpacing.lg),
          _FactsGrid(show: show, isAr: isAr, copy: s.reservation, now: now),
        ],
        // The shuttle, before the day before too.
        if (prompt == null && approved && shuttle != null) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.cardDarkElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child:
                ShuttleLines(shuttle: shuttle, isAr: isAr, copy: s.attendance),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _ReferenceStrip(reservation: reservation),
        const SizedBox(height: AppSpacing.xl),
        _Actions(reservation: reservation, now: now),
      ],
    );
  }

  /// How far away the recording is, while there is still something to wait for.
  String? _whenLabel(ReservationCopy copy, DateTime? start, bool active) {
    if (!active || start == null) return null;
    final local = start.toLocal();
    if (!local.isAfter(now)) return null;
    final days = DateUtils.dateOnly(local)
        .difference(DateUtils.dateOnly(now))
        .inDays;
    return switch (days) {
      0 => copy.today,
      1 => copy.tomorrow,
      _ => copy.inDays(days),
    };
  }
}

// ─── Status look ──────────────────────────────────────────────────────────────

/// What the status looks like and says, the waiting list included.
class _StatusLook {
  final String title;
  final String message;
  final IconData icon;

  /// The bright tone, for the pill on the poster.
  final Color color;

  /// Readable on the page, in both themes.
  final Color ink;
  final Color background;
  final Color border;

  /// Pending or approved: the recording is still something to look forward to.
  final bool isActive;

  /// Where the reservation is on its way to a ticket: 1 while the team
  /// confirms, 3 once the ticket is there. Null when that way is over.
  final int? step;

  const _StatusLook({
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
    required this.ink,
    required this.background,
    required this.border,
    required this.isActive,
    required this.step,
  });

  static _StatusLook of(Reservation r, AppStrings s, bool isAr) {
    final helper = ReservationStatusHelper(r.status);
    final step = helper.isPending
        ? 1
        : helper.isApproved
            ? 3
            : null;

    if (r.onWaitlist) {
      final look = WaitlistLook.of(r);
      return _StatusLook(
        title: r.waitlistComing ? s.waitlist.comingBadge : s.waitlist.waitingBadge,
        message: r.waitlistComing ? s.waitlist.comingBody : s.waitlist.waitingBody,
        icon: look.icon,
        color: look.color,
        ink: look.foreground,
        background: look.background,
        border: look.border,
        isActive: true,
        step: step,
      );
    }

    return _StatusLook(
      title: isAr ? helper.labelAr : helper.label,
      message: switch (r.status) {
        _ when helper.isPending => s.resDetailMsgPending,
        _ when helper.isApproved => s.resDetailMsgApproved,
        _ when helper.isRejected => s.resDetailMsgRejected,
        _ when helper.isCheckedIn => s.resDetailMsgCheckedIn,
        _ when helper.isCancelled => s.resDetailMsgCancelled,
        _ when helper.isExpired => s.resDetailMsgExpired,
        _ => '',
      },
      icon: helper.icon,
      color: helper.color,
      ink: helper.foregroundColor,
      background: helper.backgroundColor,
      border: AppColors.getStatusColor(r.status).withValues(alpha: 0.25),
      isActive: helper.isPending || helper.isApproved,
      step: step,
    );
  }
}

// ─── Hero ─────────────────────────────────────────────────────────────────────

/// The show's own image, so the reservation is recognised before a word is
/// read, with its status pinned on it.
class _Hero extends StatelessWidget {
  final Show show;
  final _StatusLook look;
  final bool isAr;
  final String? when;

  const _Hero({
    required this.show,
    required this.look,
    required this.isAr,
    required this.when,
  });

  @override
  Widget build(BuildContext context) {
    final channel = show.localizedChannel(isAr);
    const fallback =
        DecoratedBox(decoration: BoxDecoration(gradient: AppColors.hotGradient));
    final url = show.imageUrl;

    return Container(
      height: 188,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url != null && url.isNotEmpty)
            CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (_, __) => fallback,
              errorWidget: (_, __, ___) => fallback,
            )
          else
            fallback,
          // White text has to hold on any photo, in both themes.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.35, 1],
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.black.withValues(alpha: 0.05),
                  Colors.black.withValues(alpha: 0.82),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            top: 14,
            start: 14,
            end: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: _PhotoPill(
                    icon: look.icon,
                    iconColor: look.color,
                    label: look.title,
                  ),
                ),
                if (when != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: _PhotoPill(
                      icon: Icons.schedule_rounded,
                      iconColor: Colors.white,
                      label: when!,
                    ),
                  ),
                ],
              ],
            ),
          ),
          PositionedDirectional(
            start: 18,
            end: 18,
            bottom: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (channel != null && channel.isNotEmpty)
                  Text(
                    channel.toUpperCase(),
                    style: AppTypography.labelSmall.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  show.localizedTitle(isAr),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.h2
                      .copyWith(color: Colors.white, height: 1.1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small label that reads on any photo.
class _PhotoPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;

  const _PhotoPill({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassOnPhotoBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Status panel ─────────────────────────────────────────────────────────────

class _StatusPanel extends ConsumerWidget {
  final Reservation reservation;
  final _StatusLook look;

  const _StatusPanel({required this.reservation, required this.look});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final helper = ReservationStatusHelper(reservation.status);
    final reason = helper.isRejected ? reservation.rejectionReason : null;
    final expires = helper.isPending ? reservation.expiresAt : null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: look.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: look.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: look.color.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(look.icon, size: 22, color: look.ink),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      look.title,
                      style: AppTypography.h4.copyWith(
                        color: look.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      look.message,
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
          if (reason != null && reason.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              '${s.resDetailAlertRejectionTitle} : $reason',
              style: AppTypography.bodySmall.copyWith(
                fontStyle: FontStyle.italic,
                color: look.ink,
              ),
            ),
          ],
          if (look.step != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _Steps(labels: s.reservation.steps, step: look.step!),
          ],
          if (expires != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Icon(Icons.timer_outlined,
                    size: 15, color: AppColors.warningDark),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    s.reservation.expiresOn(DateFormat('dd/MM/yyyy HH:mm')
                        .format(expires.toLocal())),
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.warningDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Request, confirmation, ticket: what is done, what is happening, what comes.
class _Steps extends StatelessWidget {
  final List<String> labels;

  /// 0-based index of the step underway; past the end once all are done.
  final int step;

  const _Steps({required this.labels, required this.step});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: i < step
                        ? AppColors.primaryAction
                        : i == step
                            ? AppColors.primaryAction.withValues(alpha: 0.35)
                            : AppColors.border,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (i < step) ...[
                      Icon(Icons.check_rounded,
                          size: 13, color: AppColors.textSecondary),
                      const SizedBox(width: 3),
                    ],
                    Flexible(
                      child: Text(
                        labels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: i <= step
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                          fontWeight:
                              i == step ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (i < labels.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

// ─── Facts ────────────────────────────────────────────────────────────────────

class _FactsGrid extends StatelessWidget {
  final Show show;
  final bool isAr;
  final ReservationCopy copy;
  final DateTime now;

  const _FactsGrid({
    required this.show,
    required this.isAr,
    required this.copy,
    required this.now,
  });

  Future<void> _openDirections(String place) async {
    final uri = Uri.https(
        'www.google.com', '/maps/search/', {'api': '1', 'query': place});
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final start = show.startsAt?.toLocal();
    final localeName = isAr ? 'ar' : 'fr_FR';
    final datePattern =
        start != null && start.year != now.year ? 'EEEE d MMMM y' : 'EEEE d MMMM';
    final date =
        start != null ? DateFormat(datePattern, localeName).format(start) : '—';
    final time = start != null ? DateFormat('HH:mm').format(start) : '—';
    final place = {show.studio, show.city}
        .whereType<String>()
        .where((p) => p.trim().isNotEmpty)
        .join(', ');
    final channel = show.localizedChannel(isAr);

    Widget row(Widget a, Widget b) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: a),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: b),
            ],
          ),
        );

    return Column(
      children: [
        row(
          _FactTile(
              icon: Icons.calendar_today_rounded,
              label: copy.factDate,
              value: date),
          _FactTile(
              icon: Icons.schedule_rounded, label: copy.factTime, value: time),
        ),
        const SizedBox(height: AppSpacing.md),
        row(
          _FactTile(
            icon: Icons.location_on_outlined,
            label: copy.factPlace,
            value: place.isEmpty ? '—' : place,
            link: place.isEmpty ? null : copy.directions,
            onTap: place.isEmpty ? null : () => _openDirections(place),
          ),
          _FactTile(
            icon: Icons.live_tv_rounded,
            label: copy.factChannel,
            value: channel == null || channel.isEmpty ? '—' : channel,
          ),
        ),
      ],
    );
  }
}

class _FactTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? link;
  final VoidCallback? onTap;

  const _FactTile({
    required this.icon,
    required this.label,
    required this.value,
    this.link,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardDarkElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: AppColors.accentInk),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style:
                    AppTypography.caption.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (link != null) ...[
                const Spacer(),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        link!,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.accentInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.north_east_rounded,
                        size: 13, color: AppColors.accentInk),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Reference strip ──────────────────────────────────────────────────────────

/// The reservation's own particulars, in one line.
class _ReferenceStrip extends ConsumerWidget {
  final Reservation reservation;

  const _ReferenceStrip({required this.reservation});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final copy = s.reservation;
    final number = '#${reservation.id}';

    void copyNumber() {
      Clipboard.setData(ClipboardData(text: number));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.resDetailCopied),
          backgroundColor: AppColors.primaryAction,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }

    Widget divider() => Container(width: 1, color: AppColors.border);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: _Reference(
                label: copy.number,
                value: number,
                valueColor: AppColors.accentInk,
                trailing: Icon(Icons.copy_rounded,
                    size: 14, color: AppColors.accentInk),
                onTap: copyNumber,
              ),
            ),
            divider(),
            Expanded(
              flex: 3,
              child: _Reference(
                label: copy.seats,
                value: '${reservation.seats}',
              ),
            ),
            divider(),
            Expanded(
              flex: 4,
              child: _Reference(
                label: copy.bookedOn,
                value: DateFormat('dd/MM/yyyy')
                    .format(reservation.createdAt.toLocal()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Reference extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _Reference({
    required this.label,
    required this.value,
    this.valueColor,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 2,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: AppTypography.labelLarge.copyWith(
                      color: valueColor ?? AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 5),
                    trailing!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Actions ──────────────────────────────────────────────────────────────────

class _Actions extends ConsumerWidget {
  final Reservation reservation;
  final DateTime now;

  const _Actions({required this.reservation, required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final copy = s.reservation;
    final helper = ReservationStatusHelper(reservation.status);

    Future<void> giveBack({required bool confirmedSeat}) => giveBackPlace(
          context,
          ref,
          reservationId: reservation.id,
          confirmedSeat: confirmedSeat,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (helper.isApproved)
          _ActionButton(
            label: s.resDetailBtnViewTicket,
            icon: Icons.confirmation_number_outlined,
            onPressed: () => context.go(Routes.ticket),
            filled: true,
          ),
        // The attendance card above already offers « Je ne viens plus ».
        if (reservation.canFreeSeatAt(now) &&
            attendancePromptFor(reservation) == null) ...[
          const SizedBox(height: AppSpacing.md),
          _CantComeCard(
            copy: copy,
            onTap: () => giveBack(confirmedSeat: true),
          ),
        ],
        if (helper.isCheckedIn)
          _ActionButton(
            label: s.resDetailBtnViewUsedTicket,
            icon: Icons.confirmation_number_outlined,
            onPressed: () => context.go(Routes.ticket),
            filled: false,
            color: AppColors.successDark,
          ),
        if (helper.isExpired || helper.isRejected || helper.isCancelled)
          _ActionButton(
            label: copy.discoverShows,
            icon: Icons.explore_outlined,
            onPressed: () => context.go(Routes.home),
            filled: true,
          ),
        if (helper.canCancel)
          _ActionButton(
            label: copy.cancelRequest,
            icon: Icons.close_rounded,
            onPressed: () => giveBack(confirmedSeat: false),
            filled: false,
            color: AppColors.errorDark,
          ),
      ],
    );
  }
}

/// For someone who can no longer come: the reason to say so, then the way.
class _CantComeCard extends StatelessWidget {
  final ReservationCopy copy;
  final VoidCallback onTap;

  const _CantComeCard({required this.copy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.lg, AppSpacing.sm, AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.cardDarkElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.event_busy_rounded,
                      size: 19, color: AppColors.errorDark),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.cantComeTitle,
                        style: AppTypography.labelLarge.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        copy.cantComeBody,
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
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.errorDark,
                minimumSize: const Size(0, 44),
              ),
              child: Text(
                copy.cantCome,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.errorDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool filled;
  final Color? color;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.filled,
    this.color,
  });

  /// Dark or light ink, whichever is actually more readable on [background].
  ///
  /// Measured rather than guessed at. The usual "luminance > 0.5" shortcut gets
  /// this very button wrong: the gold sits at **0.45**, just under the line, yet
  /// dark ink reads at 10:1 on it and white at 2.1:1. The real crossover is
  /// near 0.18, so the two contrast ratios are compared directly.
  static Color _inkOn(Color background) {
    final luminance = background.computeLuminance();
    final onWhite = 1.05 / (luminance + 0.05);
    final onBlack = (luminance + 0.05) / 0.05;

    return onBlack >= onWhite ? AppColors.onSecondary : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    // L'orange d'action, pas l'or : il porte le blanc à 4,6:1 et dit la même
    // chose que tous les autres boutons de l'app.
    final resolvedColor = color ?? AppColors.primaryAction;

    if (filled) {
      return SizedBox(
        height: 52,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 20),
          label: Text(label, style: AppTypography.buttonLarge),
          style: FilledButton.styleFrom(
            backgroundColor: resolvedColor,
            foregroundColor: _inkOn(resolvedColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label,
            style: AppTypography.buttonLarge.copyWith(color: resolvedColor)),
        style: OutlinedButton.styleFrom(
          foregroundColor: resolvedColor,
          side: BorderSide(color: resolvedColor.withValues(alpha: 0.5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Error View
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  const _ErrorView({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: AppColors.error),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium
                  .copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(retryLabel, style: AppTypography.buttonLarge),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: AppColors.onSecondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonLoader.card(height: 188),
          const SizedBox(height: AppSpacing.md),
          SkeletonLoader.card(height: 96),
          const SizedBox(height: AppSpacing.lg),
          SkeletonLoader.card(height: 200),
          const SizedBox(height: AppSpacing.md),
          SkeletonLoader.card(height: 64),
        ],
      ),
    );
  }
}
