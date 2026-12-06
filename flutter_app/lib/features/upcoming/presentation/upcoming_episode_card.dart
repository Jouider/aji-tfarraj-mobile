import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:aji_tfarraj/app/copywriting/upcoming_copy.dart';
import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/motion.dart';
import 'package:aji_tfarraj/app/design_system/shadows.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/casting/presentation/widgets/casting_widgets.dart';
import 'package:aji_tfarraj/features/upcoming/domain/upcoming_episode.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/seat_alert_button.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/upcoming_episode_tile.dart';

/// Hauteur d'une carte du carrousel de l'accueil.
const double kUpcomingCardHeight = 212;

/// Un tournage à venir, en affiche : la carte du carrousel « Prochaines
/// émissions » de l'accueil.
///
/// La liste de quatre lignes identiques qu'il remplace prenait tout l'écran
/// et se lisait comme un tableau. Ici l'affiche porte la carte, la date se lit
/// d'un coup d'œil (une page de calendrier), et ce qui presse se voit : un
/// point qui respire et « Dans 2 h » le jour même, la jauge qui se remplit,
/// les dernières places en orange.
///
/// Encre « sur photo » dans les deux thèmes : le voile sous le texte est
/// sombre, l'affiche n'a pas de thème.
class UpcomingEpisodeCard extends ConsumerWidget {
  const UpcomingEpisodeCard({
    super.key,
    required this.row,
    this.width = 292,
    this.now,
  });

  final UpcomingEpisode row;
  final double width;

  /// Pour les tests : l'heure à laquelle on regarde.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(stringsProvider).upcoming;
    final isAr = ref.watch(isRtlProvider);
    final show = row.show;
    final ep = row.episode;
    final at = now ?? DateTime.now();

    final title = show.localizedTitle(isAr);
    final epLabel = ep.label.trim();
    final showEpisodeLabel =
        epLabel.isNotEmpty && epLabel.toLowerCase() != show.title.toLowerCase();
    final when = [
      upcomingDayLabel(dayOf(row.startsAt), at, copy, isAr: isAr),
      ep.hoursLabel ?? '',
    ].where((e) => e.isNotEmpty).join(' · ');
    final studio = ep.localizedStudio(isAr);
    final place =
        studio != null && studio.isNotEmpty ? studio : ep.localizedCity(isAr);

    final full = row.seatState == SeatState.full;
    final startsIn = row.startsAt.toLocal().difference(at);
    final isToday = dayOf(row.startsAt) == dayOf(at) && !startsIn.isNegative;

    return Semantics(
      button: true,
      label: [title, if (showEpisodeLabel) epLabel, when, place].join(', '),
      child: Pressable(
        onTap: () => context.push(
          full
              ? Routes.showDetail('${show.id}')
              : Routes.episodeReserve('${show.id}', '${ep.id}'),
        ),
        child: Container(
          width: width,
          height: kUpcomingCardHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.premium,
          ),
          clipBehavior: Clip.antiAlias,
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.glassOnPhotoBorder),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _Poster(url: show.imageUrl),
              // Le voile : clair en haut pour garder l'affiche, dense en bas
              // pour l'encre.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, 0.38, 1],
                    colors: [
                      Color(0x33000000),
                      Color(0x55000000),
                      Color(0xE6000000),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DateTile(day: row.startsAt.toLocal(), isAr: isAr),
                        const SizedBox(width: AppSpacing.sm),
                        // Les pastilles en colonne, côté fin : « Dans 2 h »
                        // d'abord (ce qui presse), les places dessous. Elles
                        // rétrécissent plutôt que de déborder sur une carte
                        // étroite ou avec un texte long.
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (isToday) ...[
                                _ShrinkToFit(
                                  child: GlassChip(
                                    label: copy.startsIn(startsIn.inMinutes),
                                    leading: const PulsingDot(),
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                              _ShrinkToFit(
                                child: _SeatsChip(row: row, copy: copy),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.h4.copyWith(
                        color: AppColors.inkOnPhoto,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    if (showEpisodeLabel)
                      Text(
                        epLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.inkOnPhotoMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _InfoLine(icon: Icons.schedule, text: when),
                              _InfoLine(
                                icon: Icons.location_on_outlined,
                                text: place,
                              ),
                              const SizedBox(height: 8),
                              _FillGauge(row: row),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        if (full)
                          SeatAlertButton(
                            episodeId: ep.id,
                            showId: show.id,
                            onPhoto: true,
                          )
                        else
                          const _GoButton(),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le carrousel « Prochaines émissions » de l'accueil.
class UpcomingCarousel extends StatelessWidget {
  const UpcomingCarousel({super.key, required this.rows, this.now});

  final List<UpcomingEpisode> rows;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    // Assez large pour l'affiche, assez étroit pour qu'on voie la suivante
    // dépasser : c'est ce qui dit « ça défile ».
    final width = (MediaQuery.sizeOf(context).width * 0.8).clamp(260.0, 320.0);
    return SizedBox(
      // La place de l'ombre sous les cartes.
      height: kUpcomingCardHeight + 16,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          16,
        ),
        itemCount: rows.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (_, i) => FadeSlideIn(
          index: i,
          child: UpcomingEpisodeCard(row: rows[i], width: width, now: now),
        ),
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    const fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.premiumSurfaceRaised, AppColors.premiumSurface],
        ),
      ),
      child: Align(
        alignment: Alignment(0.6, -0.3),
        child: Icon(Icons.live_tv_rounded, size: 64, color: Color(0x33F9A81C)),
      ),
    );
    final u = url;
    if (u == null || u.isEmpty) return fallback;
    return CachedNetworkImage(
      imageUrl: u,
      fit: BoxFit.cover,
      placeholder: (_, __) => fallback,
      errorWidget: (_, __, ___) => fallback,
    );
  }
}

/// La date en page de calendrier : le jour en toutes lettres, le numéro en
/// gros, le mois.
class _DateTile extends StatelessWidget {
  const _DateTile({required this.day, required this.isAr});
  final DateTime day;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final locale = isAr ? 'ar' : 'fr_FR';
    String clean(String s) => s.replaceAll('.', '').toUpperCase();
    final weekday = clean(DateFormat('EEE', locale).format(day));
    final month = clean(DateFormat('MMM', locale).format(day));
    return Container(
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            weekday,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: AppTypography.caption.copyWith(
              color: AppColors.primaryAction,
              fontWeight: FontWeight.w800,
              fontSize: 10,
              letterSpacing: 0.4,
              height: 1.1,
            ),
          ),
          Text(
            '${day.day}',
            style: AppTypography.h3.copyWith(
              color: const Color(0xFF111111),
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
          Text(
            month,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: AppTypography.caption.copyWith(
              color: const Color(0xFF555555),
              fontWeight: FontWeight.w700,
              fontSize: 10,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Une pastille à sa taille, réduite seulement si la place manque.
class _ShrinkToFit extends StatelessWidget {
  const _ShrinkToFit({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerEnd,
        child: child,
      );
}

class _SeatsChip extends StatelessWidget {
  const _SeatsChip({required this.row, required this.copy});
  final UpcomingEpisode row;
  final UpcomingCopy copy;

  @override
  Widget build(BuildContext context) {
    final left = row.episode.availableSeats;
    switch (row.seatState) {
      case SeatState.full:
        return GlassChip(label: copy.full, icon: Icons.block);
      case SeatState.last:
        return GlassChip(
          label: copy.lastSeats(left),
          icon: Icons.local_fire_department_rounded,
          color: AppColors.warning,
          foreground: AppColors.onSecondary,
        );
      case SeatState.open:
        return GlassChip(
          label: copy.seatsLeft(left),
          icon: Icons.event_seat_rounded,
        );
    }
  }
}

/// Ce qui est déjà réservé, en jauge : elle se remplit d'une ouverture à
/// l'autre, et c'est ce qui donne envie de ne pas attendre.
class _FillGauge extends StatelessWidget {
  const _FillGauge({required this.row});
  final UpcomingEpisode row;

  @override
  Widget build(BuildContext context) {
    final ep = row.episode;
    if (ep.capacity <= 0) return const SizedBox.shrink();
    final filled = (ep.reservedSeats / ep.capacity).clamp(0.0, 1.0);
    final color = switch (row.seatState) {
      SeatState.full => AppColors.error,
      SeatState.last => AppColors.warning,
      SeatState.open => AppColors.accentInkOnPhoto,
    };
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 5,
        child: Stack(
          children: [
            Container(color: Colors.white.withValues(alpha: 0.18)),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: filled),
              duration:
                  still ? Duration.zero : const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: v,
                child: Container(color: color),
              ),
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
          Icon(icon, size: 13, color: AppColors.accentInkOnPhoto),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: AppColors.inkOnPhotoMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// « Réserver », sans mot : une pastille dorée et sa flèche.
class _GoButton extends StatelessWidget {
  const _GoButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.secondary,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.45),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        Icons.arrow_forward_rounded,
        color: AppColors.inkOn(AppColors.secondary),
        size: 22,
      ),
    );
  }
}
