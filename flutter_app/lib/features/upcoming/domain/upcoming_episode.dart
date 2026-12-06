import 'package:aji_tfarraj/features/shows/domain/episode.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';

/// En dessous, on parle de « dernières places » : ça presse.
const int kLastSeatsThreshold = 10;

/// Où en est un tournage : des places, les dernières, ou complet.
enum SeatState { open, last, full }

/// Un tournage à venir, avec son émission : une ligne de « Prochaines
/// émissions ».
class UpcomingEpisode {
  const UpcomingEpisode(this.show, this.episode);

  final Show show;
  final Episode episode;

  /// Toujours daté : [buildUpcomingEpisodes] écarte les autres.
  DateTime get startsAt => episode.startsAt!;

  SeatState get seatState {
    final left = episode.availableSeats;
    if (left <= 0) return SeatState.full;
    if (left <= kLastSeatsThreshold) return SeatState.last;
    return SeatState.open;
  }
}

/// Les tournages datés et à venir de toutes les émissions, du plus proche au
/// plus lointain. Un tournage sans date n'y est pas : on ne peut pas le
/// réserver, il n'a rien à faire dans un agenda.
///
/// Une émission qui ne détaille pas ses épisodes (ancien serveur) compte pour
/// son `next_episode`. Une émission inactive ou un épisode inactif ne
/// compte pas. Un même épisode n'apparaît qu'une fois, même s'il est à la
/// fois dans `episodes` et dans `next_episode`.
List<UpcomingEpisode> buildUpcomingEpisodes(
  Iterable<Show> shows,
  DateTime now,
) {
  final seen = <int>{};
  final rows = <UpcomingEpisode>[];
  for (final show in shows) {
    if (!show.isActive) continue;
    final episodes = show.episodes.isNotEmpty
        ? show.episodes
        : [if (show.nextEpisode != null) show.nextEpisode!];
    for (final ep in episodes) {
      final start = ep.startsAt;
      if (start == null || !ep.isActive || !start.isAfter(now)) continue;
      if (!seen.add(ep.id)) continue;
      rows.add(UpcomingEpisode(show, ep));
    }
  }
  rows.sort((a, b) {
    final byDate = a.startsAt.compareTo(b.startsAt);
    return byDate != 0 ? byDate : a.episode.id.compareTo(b.episode.id);
  });
  return rows;
}

/// Le jour (à l'heure du téléphone) d'un tournage : sert à grouper l'écran.
DateTime dayOf(DateTime t) {
  final l = t.toLocal();
  return DateTime(l.year, l.month, l.day);
}

/// Les tournages groupés par jour, dans l'ordre. L'ordre des lignes est
/// gardé tel quel.
List<({DateTime day, List<UpcomingEpisode> rows})> groupByDay(
  List<UpcomingEpisode> rows,
) {
  final out = <({DateTime day, List<UpcomingEpisode> rows})>[];
  for (final r in rows) {
    final d = dayOf(r.startsAt);
    if (out.isEmpty || out.last.day != d) {
      out.add((day: d, rows: [r]));
    } else {
      out.last.rows.add(r);
    }
  }
  return out;
}
