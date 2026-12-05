import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:aji_tfarraj/app/copywriting/upcoming_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/upcoming/domain/upcoming_episode.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/seat_alert_button.dart';

/// « Aujourd'hui », « Demain », sinon « samedi 12 décembre ».
String upcomingDayLabel(
  DateTime day,
  DateTime now,
  UpcomingCopy copy, {
  required bool isAr,
}) {
  final today = dayOf(now);
  final diff = day.difference(today).inDays;
  if (diff == 0) return copy.today;
  if (diff == 1) return copy.tomorrow;
  return DateFormat('EEEE d MMMM', isAr ? 'ar' : 'fr_FR').format(day);
}

/// Une ligne de « Prochaines émissions » : l'affiche, l'émission, l'heure, le
/// lieu, et les places — ou « M'alerter » quand c'est complet.
///
/// [showDay] : la date devant l'heure, pour une liste qui n'est pas groupée
/// par jour (l'accueil).
class UpcomingEpisodeTile extends ConsumerWidget {
  const UpcomingEpisodeTile({
    super.key,
    required this.row,
    this.showDay = false,
  });

  final UpcomingEpisode row;
  final bool showDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final copy = s.upcoming;
    final isAr = ref.watch(isRtlProvider);
    final show = row.show;
    final ep = row.episode;
    final title = show.localizedTitle(isAr);
    final epLabel = ep.label.trim();
    final showEpisodeLabel =
        epLabel.isNotEmpty && epLabel.toLowerCase() != show.title.toLowerCase();

    final when = [
      if (showDay)
        upcomingDayLabel(dayOf(row.startsAt), DateTime.now(), copy, isAr: isAr),
      ep.hoursLabel ?? '',
    ].where((e) => e.isNotEmpty).join(' · ');
    final studio = ep.localizedStudio(isAr);
    final place = studio != null && studio.isNotEmpty
        ? '$studio, ${ep.localizedCity(isAr)}'
        : ep.localizedCity(isAr);

    final full = row.seatState == SeatState.full;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push(full
          ? Routes.showDetail('${show.id}')
          : Routes.episodeReserve('${show.id}', '${ep.id}')),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardDarkElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 56,
                height: 56,
                child: show.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: show.imageUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            Container(color: AppColors.backgroundGrey),
                        errorWidget: (_, __, ___) => const _PosterFallback(),
                      )
                    : const _PosterFallback(),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (showEpisodeLabel)
                    Text(
                      epLabel,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 4),
                  if (when.isNotEmpty)
                    _InfoLine(icon: Icons.schedule, text: when),
                  _InfoLine(icon: Icons.location_on_outlined, text: place),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Borné : sur un petit écran, ou en arabe, le titre garde sa
            // place ; le badge passe sur deux lignes plutôt que de l'écraser.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 112),
              child: full
                  ? SeatAlertButton(episodeId: ep.id, showId: show.id)
                  : _SeatsChip(row: row, copy: copy),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 12, color: AppColors.accentInk),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: AppTypography.caption.copyWith(
                color: AppColors.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeatsChip extends StatelessWidget {
  const _SeatsChip({required this.row, required this.copy});
  final UpcomingEpisode row;
  final UpcomingCopy copy;

  @override
  Widget build(BuildContext context) {
    final left = row.episode.availableSeats;
    final last = row.seatState == SeatState.last;
    final fg = last ? AppColors.warningDark : AppColors.accentInk;
    final bg = last
        ? AppColors.warningLight
        : AppColors.secondary.withValues(alpha: 0.12);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        last ? copy.lastSeats(left) : copy.seatsLeft(left),
        textAlign: TextAlign.center,
        maxLines: 2,
        style: AppTypography.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback();

  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.backgroundGrey,
        child: Icon(Icons.tv, size: 22, color: AppColors.textLight),
      );
}
