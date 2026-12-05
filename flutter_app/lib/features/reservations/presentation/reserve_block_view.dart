import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/app/copywriting/reserve_block_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:aji_tfarraj/features/reservations/data/reservations_repository.dart';
import 'package:aji_tfarraj/features/reservations/domain/reserve_block.dart';
import 'package:aji_tfarraj/features/shows/domain/episode.dart';

/// What blocks the signed-in user from reserving [episode] right now, from
/// what the app already knows: their profile and their reservations. Null when
/// nothing does, or while the reservations are not loaded — the server then
/// decides.
ReserveBlock? watchReserveBlock(
  WidgetRef ref, {
  required int showId,
  required Episode episode,
}) {
  final user = ref.watch(loginAuthStateProvider).user;
  final reservations = ref.watch(myReservationsProvider).valueOrNull;
  return reserveBlockFor(
    showId: showId,
    episode: episode,
    user: user,
    reservations: reservations,
    now: DateTime.now(),
  );
}

/// The words of a block: a title, a sentence, and the label of the button
/// that replaces « Réserver ».
class ReserveBlockTexts {
  final String title;
  final String body;
  final String cta;

  const ReserveBlockTexts(this.title, this.body, this.cta);

  factory ReserveBlockTexts.of(
    ReserveBlock block,
    ReserveBlockCopy c, {
    required bool isAr,
    required String soldOutCta,
    String? fallbackMessage,
  }) {
    return switch (block.reason) {
      ReserveBlockReason.alreadyReserved => ReserveBlockTexts(
          c.alreadyReservedTitle,
          c.alreadyReservedBody,
          block.reservation != null
              ? c.alreadyReservedCta
              : c.seeMyReservations,
        ),
      ReserveBlockReason.rejected =>
        ReserveBlockTexts(c.rejectedTitle, c.rejectedBody, c.rejectedCta),
      ReserveBlockReason.unavailable => ReserveBlockTexts(
          c.unavailableTitle, c.unavailableBody, c.unavailableTitle),
      ReserveBlockReason.soldOut =>
        ReserveBlockTexts(c.soldOutTitle, c.soldOutBody, soldOutCta),
      ReserveBlockReason.age =>
        ReserveBlockTexts(c.ageTitle, c.ageBody, c.ageTitle),
      ReserveBlockReason.sameDay => ReserveBlockTexts(
          c.sameDayTitle,
          c.sameDayBody(block.reservation?.show?.localizedTitle(isAr)),
          c.sameDayCta,
        ),
      ReserveBlockReason.profileIncomplete => ReserveBlockTexts(
          c.profileTitle,
          c.profileBody(missingProfileLabels(c, block.missingFields)),
          c.profileCta,
        ),
      // Never shown as a block: these fall back to the plain error banner.
      ReserveBlockReason.network ||
      ReserveBlockReason.unknown =>
        ReserveBlockTexts(fallbackMessage ?? '', '', ''),
    };
  }
}

/// The way out of a block, or null when there is none to offer (full,
/// refused, too young, closed): the button then stays greyed out.
VoidCallback? reserveBlockWayOut(BuildContext context, ReserveBlock block) {
  switch (block.reason) {
    case ReserveBlockReason.alreadyReserved:
    case ReserveBlockReason.sameDay:
      final r = block.reservation;
      return r != null
          ? () => context.push(Routes.reservationDetail(r.id.toString()))
          : () => context.push(Routes.myReservations);
    case ReserveBlockReason.profileIncomplete:
      return () => context.push(Routes.editProfile);
    default:
      return null;
  }
}

/// A block explained where « Réserver » would be: what, why, nothing to tap.
/// The way out is the screen's main button, so it is never offered twice.
class ReserveBlockNotice extends StatelessWidget {
  final ReserveBlock block;
  final ReserveBlockTexts texts;

  /// Without the card, in smaller type: above the show's sticky bar, where
  /// every line costs room on the poster.
  final bool compact;

  const ReserveBlockNotice({
    super.key,
    required this.block,
    required this.texts,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, ink, fill) = reserveBlockTone(block.reason);
    if (compact) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, color: ink, size: 16),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: texts.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (texts.body.isNotEmpty) TextSpan(text: ' · ${texts.body}'),
                ],
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption
                  .copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: ink.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: ink, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texts.title,
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (texts.body.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    texts.body,
                    style: AppTypography.bodySmall
                        .copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A block in place of an episode's « Réserver » button: « Réservé »,
/// « Même jour »… Tappable when it leads somewhere (the reservation).
class ReserveBlockChip extends StatelessWidget {
  final ReserveBlock block;
  final String label;
  final VoidCallback? onTap;

  const ReserveBlockChip({
    super.key,
    required this.block,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, ink, fill) = reserveBlockTone(block.reason);
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ink.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: ink),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 2),
                Icon(Icons.chevron_right, size: 14, color: ink),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The short label of a block on an episode card, or null when the card
/// keeps its « Réserver » button: an incomplete profile is fixed from the
/// booking screen, which explains it; « Complet » and « Bientôt » have their
/// own badges already.
String? reserveBlockChipLabel(ReserveBlock block, ReserveBlockCopy c) {
  return switch (block.reason) {
    ReserveBlockReason.alreadyReserved => c.alreadyReservedChip,
    ReserveBlockReason.sameDay => c.sameDayChip,
    ReserveBlockReason.rejected => c.rejectedChip,
    ReserveBlockReason.age => c.ageChip,
    _ => null,
  };
}

/// Icon, ink and fill of a block: green when the user already has what they
/// came for, amber when they can fix it, red when nothing can be done.
(IconData, Color, Color) reserveBlockTone(ReserveBlockReason reason) {
  return switch (reason) {
    ReserveBlockReason.alreadyReserved => (
        Icons.check_circle_outline,
        AppColors.successDark,
        AppColors.successLight,
      ),
    ReserveBlockReason.sameDay => (
        Icons.event_busy_outlined,
        AppColors.warningDark,
        AppColors.warningLight,
      ),
    ReserveBlockReason.profileIncomplete => (
        Icons.person_outline,
        AppColors.warningDark,
        AppColors.warningLight,
      ),
    _ => (
        Icons.block_outlined,
        AppColors.errorDark,
        AppColors.errorLight,
      ),
  };
}

/// Logs `reserve_error` with stage `precheck` once per screen and per
/// (episode, reason), when a block is actually on screen.
///
/// A server refusal counts for its (episode, reason) too: once the reloaded
/// list shows the same block before the tap, it is the same failure, already
/// logged as `server`.
///
/// After the frame, and only if the route is the visible one: a screen left
/// underneath (the show, while its booking screen is open) rebuilds when the
/// new reservation lands, and would otherwise log an « already reserved »
/// nobody saw.
class ReserveBlockLog {
  final _seen = <String>{};

  static String _key(int? episodeId, ReserveBlockReason reason) =>
      '$episodeId:${reason.name}';

  /// The server already said it: do not count it again as `precheck`.
  void loggedByServer(int? episodeId, ReserveBlockReason reason) =>
      _seen.add(_key(episodeId, reason));

  void shown(
    BuildContext context,
    WidgetRef ref,
    ReserveBlock block, {
    required int showId,
    required int? episodeId,
  }) {
    final key = _key(episodeId, block.reason);
    if (_seen.contains(key)) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted || _seen.contains(key)) return;
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
      _seen.add(key);
      ref.read(analyticsServiceProvider).logReserveError(
            reason: block.reason.analyticsName,
            stage: 'precheck',
            showId: showId,
            episodeId: episodeId,
            missingFields: block.missingFields,
          );
    });
  }
}
