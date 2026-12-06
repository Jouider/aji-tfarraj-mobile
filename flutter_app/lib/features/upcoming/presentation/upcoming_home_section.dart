import 'package:flutter/material.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';
import 'package:aji_tfarraj/features/upcoming/domain/upcoming_episode.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/upcoming_episode_tile.dart';

/// Combien de tournages l'accueil montre avant « Tout voir ».
const int kHomeUpcomingCount = 4;

/// Les prochains tournages pour l'accueil, calculés depuis les émissions
/// qu'il a déjà chargées : pas de requête de plus. L'écran complet, lui,
/// charge toutes les pages.
List<UpcomingEpisode> homeUpcomingRows(List<Show> shows, DateTime now) =>
    buildUpcomingEpisodes(shows, now).take(kHomeUpcomingCount).toList();

/// La liste sous le titre « Prochaines émissions » de l'accueil.
class UpcomingHomeList extends StatelessWidget {
  const UpcomingHomeList({super.key, required this.rows});

  final List<UpcomingEpisode> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: UpcomingEpisodeTile(row: r, showDay: true),
            ),
        ],
      ),
    );
  }
}
