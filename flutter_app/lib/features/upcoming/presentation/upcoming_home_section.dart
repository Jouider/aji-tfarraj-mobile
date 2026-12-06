import 'package:flutter/material.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';
import 'package:aji_tfarraj/features/upcoming/domain/upcoming_episode.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/upcoming_episode_card.dart';

/// Combien de tournages l'accueil montre avant « Tout voir ».
const int kHomeUpcomingCount = 4;

/// Les prochains tournages pour l'accueil, calculés depuis les émissions
/// qu'il a déjà chargées : pas de requête de plus. L'écran complet, lui,
/// charge toutes les pages.
List<UpcomingEpisode> homeUpcomingRows(List<Show> shows, DateTime now) =>
    buildUpcomingEpisodes(shows, now).take(kHomeUpcomingCount).toList();

/// Sous le titre « Prochaines émissions » de l'accueil : le carrousel des
/// prochains tournages, en affiches.
class UpcomingHomeList extends StatelessWidget {
  const UpcomingHomeList({super.key, required this.rows});

  final List<UpcomingEpisode> rows;

  @override
  Widget build(BuildContext context) => UpcomingCarousel(rows: rows);
}
