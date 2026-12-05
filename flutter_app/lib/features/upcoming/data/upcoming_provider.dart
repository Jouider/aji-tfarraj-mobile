import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aji_tfarraj/features/shows/data/shows_repository.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';
import 'package:aji_tfarraj/features/upcoming/domain/upcoming_episode.dart';

/// Au plus 4 pages de 50 émissions : bien plus que le catalogue, et une
/// limite si le serveur répondait toujours `hasMore`.
const int _kMaxPages = 4;

/// Toutes les émissions actives, page après page : l'agenda doit montrer
/// tout ce qui se tourne, pas seulement la première page de l'accueil.
Future<List<Show>> fetchAllShows(ShowsRepository repo) async {
  final shows = <Show>[];
  for (var page = 1; page <= _kMaxPages; page++) {
    final res =
        await repo.fetchShowsPaginated(page: page, perPage: kMaxPerPage);
    shows.addAll(res.shows);
    if (!res.hasMore) break;
  }
  return shows;
}

/// « Prochaines émissions » : les tournages à venir, toutes émissions
/// confondues, du plus proche au plus lointain.
final upcomingEpisodesProvider =
    FutureProvider.autoDispose<List<UpcomingEpisode>>((ref) async {
  final shows = await fetchAllShows(ref.watch(showsRepositoryProvider));
  return buildUpcomingEpisodes(shows, DateTime.now());
});
