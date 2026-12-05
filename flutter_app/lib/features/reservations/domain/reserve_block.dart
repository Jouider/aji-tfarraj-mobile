import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/auth/domain/user.dart';
import 'package:aji_tfarraj/features/reservations/domain/reservation.dart';
import 'package:aji_tfarraj/features/shows/domain/episode.dart';

/// Pourquoi une réservation ne peut pas (ou n'a pas pu) passer.
///
/// Le nom analytique ([analyticsName]) est la valeur du paramètre `reason` de
/// l'événement `reserve_error` : ne pas le renommer, les tableaux de bord en
/// dépendent.
enum ReserveBlockReason {
  /// Une demande existe déjà pour cet épisode (ni annulée, ni refusée).
  alreadyReserved('already_reserved'),

  /// Le staff a refusé une demande pour cet épisode : le serveur interdit
  /// d'en refaire une.
  rejected('rejected'),

  /// L'épisode n'est plus ouvert : désactivé, déjà passé, ou introuvable.
  unavailable('unavailable'),

  /// Plus une place.
  soldOut('sold_out'),

  /// Moins de 18 ans d'après la date de naissance du profil.
  age('age'),

  /// Déjà confirmé(e) le même jour sur une autre émission : le staff ne peut
  /// approuver qu'une émission par jour et par personne.
  sameDay('same_day'),

  /// Le serveur refusera tant que le profil n'est pas complet.
  profileIncomplete('profile_incomplete'),

  /// Le téléphone n'a pas joint le serveur.
  network('network'),

  /// Tout le reste : 401, 429, 5xx, réponse illisible, refus sans code connu.
  unknown('unknown');

  const ReserveBlockReason(this.analyticsName);

  final String analyticsName;
}

/// Un blocage, avec ce qu'il faut pour l'expliquer et proposer la sortie.
class ReserveBlock {
  final ReserveBlockReason reason;

  /// La réservation en cause : celle qui existe déjà ([alreadyReserved]) ou
  /// celle qui occupe déjà la journée ([sameDay]). Null quand le refus vient
  /// du serveur, qui ne la renvoie pas.
  final Reservation? reservation;

  /// Les champs du profil qui manquent, tels que le serveur les nomme
  /// (`birthday`, `phone_number`…). Vide hors [profileIncomplete].
  final List<String> missingFields;

  const ReserveBlock(
    this.reason, {
    this.reservation,
    this.missingFields = const [],
  });
}

/// Statuts qui comptent comme « déjà réservé » pour le serveur : tout sauf une
/// demande annulée ou refusée (`ReservationController::store`).
const _releasedStatuses = {'cancelled', 'rejected'};

/// Statuts qui occupent la journée : le serveur refuse d'approuver une
/// deuxième émission le même jour (`ReservationWorkflowService::sameDayConflict`).
const _dayTakingStatuses = {'approved', 'checked_in'};

/// Champs du profil que l'app ne bloque pas d'elle-même : la photo peut
/// manquer un instant côté serveur juste après l'envoi (même règle que
/// l'ancien contrôle de l'écran émission).
const _laggingProfileFields = {'avatar', 'avatar_url'};

/// L'âge minimum pour assister à un tournage (règlement, case des conditions).
const minimumAge = 18;

/// Ce qui empêche [user] de réserver [episode], connu AVANT d'appuyer.
///
/// Retourne null quand rien ne bloque — ou quand on ne sait pas : sans la
/// liste des réservations (pas encore chargée, hors ligne) ou sans profil, on
/// laisse passer et le serveur tranche. Mieux vaut un refus du serveur qu'un
/// faux blocage.
///
/// L'ordre compte : d'abord ce que la personne a déjà (sa réservation), puis
/// ce qui ne dépend pas d'elle (épisode fermé, complet, âge), enfin ce qu'elle
/// peut régler (journée prise, profil). Inutile de lui faire compléter son
/// profil pour découvrir ensuite que c'est complet.
///
/// Un épisode sans date (« Bientôt ») n'est bloqué que par ce qui le
/// concerne déjà : les écrans affichent « Bientôt » sans en faire une erreur.
ReserveBlock? reserveBlockFor({
  required int showId,
  required Episode episode,
  required User? user,
  required List<Reservation>? reservations,
  required DateTime now,
}) {
  final mine = reservations ?? const <Reservation>[];
  final forEpisode = mine.where((r) => r.episodeId == episode.id);

  for (final r in forEpisode) {
    if (!_releasedStatuses.contains(r.status)) {
      return ReserveBlock(ReserveBlockReason.alreadyReserved, reservation: r);
    }
  }
  if (forEpisode.any((r) => r.status == 'rejected')) {
    return const ReserveBlock(ReserveBlockReason.rejected);
  }

  final start = episode.startsAt;
  if (!episode.isActive || (start != null && !now.isBefore(start))) {
    return const ReserveBlock(ReserveBlockReason.unavailable);
  }
  if (episode.isSoldOut) {
    return const ReserveBlock(ReserveBlockReason.soldOut);
  }
  if (start == null) return null;

  final birthday = user?.dateOfBirth;
  if (birthday != null && ageOn(birthday, now) < minimumAge) {
    return const ReserveBlock(ReserveBlockReason.age);
  }

  for (final r in mine) {
    final otherStart = r.show?.startsAt;
    if (r.showId != showId &&
        _dayTakingStatuses.contains(r.status) &&
        otherStart != null &&
        _sameServerDay(otherStart, start)) {
      return ReserveBlock(ReserveBlockReason.sameDay, reservation: r);
    }
  }

  if (user != null && !user.profileComplete) {
    final missing = user.missingProfileFields
        .where((f) => !_laggingProfileFields.contains(f))
        .toList();
    if (missing.isNotEmpty) {
      return ReserveBlock(
        ReserveBlockReason.profileIncomplete,
        missingFields: missing,
      );
    }
  }

  return null;
}

/// Les années révolues à [on], comme Carbon `->age` côté serveur.
int ageOn(DateTime birthday, DateTime on) {
  var age = on.year - birthday.year;
  if (on.month < birthday.month ||
      (on.month == birthday.month && on.day < birthday.day)) {
    age--;
  }
  return age;
}

/// Le même jour au sens du serveur : il compare les dates en UTC
/// (`whereDate`, fuseau de l'app Laravel). Comparer en heure du téléphone
/// bloquerait, à minuit près, des cas que le staff peut approuver.
bool _sameServerDay(DateTime a, DateTime b) {
  final ua = a.toUtc();
  final ub = b.toUtc();
  return ua.year == ub.year && ua.month == ub.month && ua.day == ub.day;
}

/// Codes du serveur qui ferment l'épisode à la réservation.
const _unavailableCodes = {
  'EPISODE_UNAVAILABLE',
  'EPISODE_NOT_SCHEDULED',
  'SHOW_INACTIVE',
  'NO_UPCOMING_EPISODE',
};

/// Ce que dit un refus de `POST /reservations`, APRÈS l'appui.
///
/// Le serveur ne donne pas de `code` à tous ses refus : « déjà réservé » se
/// reconnaît au champ `reserved_seats` du corps, « complet » au champ
/// `available_seats`. Le texte du message n'est jamais lu : il change.
ReserveBlock classifyReserveError(ApiException e) {
  if (e.isNetwork) return const ReserveBlock(ReserveBlockReason.network);

  switch (e.code) {
    case 'PROFILE_INCOMPLETE':
      final fields = e.body?['missing_fields'];
      return ReserveBlock(
        ReserveBlockReason.profileIncomplete,
        missingFields: fields is List
            ? fields
                .map((f) => f.toString())
                .where((f) => !_laggingProfileFields.contains(f))
                .toList()
            : const [],
      );
    case 'RESERVATION_REJECTED':
      return const ReserveBlock(ReserveBlockReason.rejected);
  }
  if (_unavailableCodes.contains(e.code)) {
    return const ReserveBlock(ReserveBlockReason.unavailable);
  }

  final body = e.body;
  if (e.statusCode == 422 && body != null) {
    if (body.containsKey('reserved_seats')) {
      return const ReserveBlock(ReserveBlockReason.alreadyReserved);
    }
    if (body.containsKey('available_seats')) {
      return const ReserveBlock(ReserveBlockReason.soldOut);
    }
  }

  return const ReserveBlock(ReserveBlockReason.unknown);
}
