import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/app/auth/token_storage.dart' show authStateProvider;
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/notifications/data/notification_repository.dart'
    show sharedPreferencesProvider;

/// Les épisodes suivis, gardés sur le téléphone : la cloche s'affiche pleine
/// dès l'ouverture, avant la réponse du serveur.
const String kSeatAlertsPrefsKey = 'seat_alert_episode_ids';

/// L'alerte « une place s'est libérée » sur un tournage complet.
///
/// - `GET /api/me/seat-alerts` → `{"data": [{"episode_id": 12}, …]}` (ou une
///   liste d'identifiants) : les alertes du compte.
/// - `POST /api/episodes/{id}/seat-alert` : s'inscrire.
/// - `DELETE /api/episodes/{id}/seat-alert` : se désinscrire.
///
/// Le serveur envoie ensuite une notification `type: seat_available` (voir
/// `docs/upcoming-and-seat-alerts.md`).
class SeatAlertsRepository {
  SeatAlertsRepository(this._api);

  final ApiClient _api;

  Future<Set<int>> fetch() async {
    final res = await _api.get<dynamic>('/api/me/seat-alerts');
    return parseSeatAlertIds(res.data);
  }

  Future<void> subscribe(int episodeId) =>
      _api.post<dynamic>('/api/episodes/$episodeId/seat-alert');

  Future<void> unsubscribe(int episodeId) =>
      _api.delete<dynamic>('/api/episodes/$episodeId/seat-alert');
}

/// Lit la réponse de `GET /api/me/seat-alerts`, quelle que soit sa forme :
/// `{"data": [...]}` ou une liste ; chaque élément un identifiant ou un objet
/// avec `episode_id` (à défaut `id`). Ce qui ne se lit pas est ignoré.
@visibleForTesting
Set<int> parseSeatAlertIds(dynamic body) {
  final list = body is Map ? body['data'] : body;
  if (list is! List) return {};
  final ids = <int>{};
  for (final e in list) {
    final v = e is Map ? (e['episode_id'] ?? e['id']) : e;
    final id = v is int ? v : int.tryParse('$v');
    if (id != null) ids.add(id);
  }
  return ids;
}

final seatAlertsRepositoryProvider = Provider<SeatAlertsRepository>(
  (ref) => SeatAlertsRepository(ref.watch(apiClientProvider)),
);

/// Pourquoi un toucher sur la cloche n'a pas abouti.
enum SeatAlertFailure { needsLogin, unavailable, other }

class SeatAlertException implements Exception {
  const SeatAlertException(this.reason, [this.apiError]);
  final SeatAlertFailure reason;
  final ApiException? apiError;
}

/// Les épisodes pour lesquels la personne attend une place.
class SeatAlertsNotifier extends Notifier<Set<int>> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  Set<int> build() {
    final auth = ref.watch(authStateProvider);
    final token = auth.valueOrNull;
    // Déconnecté : les alertes étaient celles du compte, pas du téléphone.
    if (auth.hasValue && (token == null || token.isEmpty)) {
      _prefs.remove(kSeatAlertsPrefsKey);
      return {};
    }
    final saved = _prefs.getStringList(kSeatAlertsPrefsKey) ?? const [];
    // Le compte fait foi : on rafraîchit dès qu'une personne est connectée.
    if (token != null && token.isNotEmpty) {
      Future.microtask(sync);
    }
    return saved.map(int.tryParse).whereType<int>().toSet();
  }

  bool isOn(int episodeId) => state.contains(episodeId);

  /// Recharge depuis le serveur. Silencieux : un serveur qui ne connaît pas
  /// encore l'alerte, ou pas de réseau, garde l'état du téléphone.
  Future<void> sync() async {
    try {
      final ids = await ref.read(seatAlertsRepositoryProvider).fetch();
      _set(ids);
    } catch (_) {}
  }

  /// Active ou retire l'alerte. Le changement s'affiche tout de suite et
  /// revient en arrière si le serveur refuse.
  Future<bool> toggle(int episodeId, {int? showId}) async {
    final token = ref.read(authStateProvider).valueOrNull;
    if (token == null || token.isEmpty) {
      throw const SeatAlertException(SeatAlertFailure.needsLogin);
    }
    final before = state;
    final turnOn = !before.contains(episodeId);
    _set(turnOn ? {...before, episodeId} : ({...before}..remove(episodeId)));
    try {
      final repo = ref.read(seatAlertsRepositoryProvider);
      turnOn
          ? await repo.subscribe(episodeId)
          : await repo.unsubscribe(episodeId);
      ref
          .read(analyticsServiceProvider)
          .logSeatAlert(episodeId: episodeId, showId: showId, on: turnOn);
      return turnOn;
    } catch (e) {
      final err = ApiException.from(e);
      // Retirer une alerte que le serveur n'a plus : c'est fait.
      if (!turnOn && err.isNotFound) return false;
      _set(before);
      if (err.isUnauthenticated) {
        throw SeatAlertException(SeatAlertFailure.needsLogin, err);
      }
      // 404 / 405 : un serveur qui n'a pas encore la route.
      if (err.isNotFound || err.statusCode == 405) {
        throw SeatAlertException(SeatAlertFailure.unavailable, err);
      }
      throw SeatAlertException(SeatAlertFailure.other, err);
    }
  }

  void _set(Set<int> ids) {
    state = ids;
    _prefs.setStringList(
      kSeatAlertsPrefsKey,
      ids.map((e) => '$e').toList(),
    );
  }
}

final seatAlertsProvider =
    NotifierProvider<SeatAlertsNotifier, Set<int>>(SeatAlertsNotifier.new);
