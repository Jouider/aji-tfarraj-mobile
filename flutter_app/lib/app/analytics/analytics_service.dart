import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Central analytics service — thin wrapper around FirebaseAnalytics.
/// The 5 events of the Trello card, plus `reserve_error`.
class AnalyticsService {
  final FirebaseAnalytics? _analytics;

  AnalyticsService(this._analytics);

  /// GA4 user property `user_role` (custom dimension "Role", user scope).
  /// Pass null on logout so the next person on the device isn't tagged.
  Future<void> setUserRole(String? role) async {
    try {
      await _analytics?.setUserProperty(name: 'user_role', value: role);
    } catch (_) {
      // Analytics must never break the auth flow.
    }
  }

  /// User opens a show detail screen.
  Future<void> logViewShow({
    required int showId,
    required String showTitle,
  }) async {
    await _analytics?.logEvent(
      name: 'view_show',
      parameters: {
        'show_id': showId,
        'show_title': showTitle,
      },
    );
  }

  /// User taps "Confirmer la réservation" — before the API call.
  Future<void> logReserveAttempt({
    required int showId,
    required int seats,
  }) async {
    await _analytics?.logEvent(
      name: 'reserve_attempt',
      parameters: {
        'show_id': showId,
        'seats': seats,
      },
    );
  }

  /// API returns a created reservation — reservation submitted successfully.
  Future<void> logReserveSuccess({
    required int showId,
    required int reservationId,
    required int seats,
  }) async {
    await _analytics?.logEvent(
      name: 'reserve_success',
      parameters: {
        'show_id': showId,
        'reservation_id': reservationId,
        'seats': seats,
      },
    );
  }

  /// A reservation that cannot go through, and why.
  ///
  /// [stage] says when it was found:
  /// - `precheck`: the app saw it BEFORE the tap and showed the block instead
  ///   of the button — logged once per screen and per episode;
  /// - `server`: the user tapped « Confirmer » and the server refused.
  ///
  /// [reason] is a [ReserveBlockReason.analyticsName]: `already_reserved`,
  /// `rejected`, `unavailable`, `sold_out`, `age`, `same_day`,
  /// `profile_incomplete`, `network`, `unknown`. [statusCode] and [errorCode]
  /// come with `server` only; [missingFields] with `profile_incomplete`.
  /// See docs/reserve-errors.md.
  Future<void> logReserveError({
    required String reason,
    required String stage,
    required int showId,
    int? episodeId,
    int? statusCode,
    String? errorCode,
    List<String> missingFields = const [],
  }) async {
    await _analytics?.logEvent(
      name: 'reserve_error',
      parameters: {
        'reason': reason,
        'stage': stage,
        'show_id': showId,
        if (episodeId != null) 'episode_id': episodeId,
        if (statusCode != null) 'status_code': statusCode,
        if (errorCode != null) 'error_code': _param(errorCode),
        if (missingFields.isNotEmpty)
          'missing_fields': _param(missingFields.join(',')),
      },
    );
  }

  /// Firebase drops string parameters longer than 100 characters.
  static String _param(String value) =>
      value.length <= 100 ? value : value.substring(0, 100);

  /// User lands on the ticket screen and a valid ticket is displayed.
  Future<void> logTicketGenerated({
    required String ticketCode,
    required int showId,
  }) async {
    await _analytics?.logEvent(
      name: 'ticket_generated',
      parameters: {
        'ticket_code': ticketCode,
        'show_id': showId,
      },
    );
  }

  /// A broadcast push notification was opened (tap on it, or « Ouvrir » on the
  /// in-app banner). campaign_id is the send's id in the panel history.
  Future<void> logNotificationOpen({required int campaignId}) async {
    await _analytics?.logEvent(
      name: 'notification_open',
      parameters: {'campaign_id': campaignId},
    );
  }

  /// App detects a ticket with checked_in status for the first time.
  Future<void> logCheckinSuccess({
    required String ticketCode,
    required int showId,
  }) async {
    await _analytics?.logEvent(
      name: 'checkin_success',
      parameters: {
        'ticket_code': ticketCode,
        'show_id': showId,
      },
    );
  }

  /// Un écran de rétention ouvert (agenda, fidélité…). `screen_view`
  /// standard : il remonte dans le rapport « Pages et écrans ».
  Future<void> logScreen(String name) async {
    try {
      await _analytics?.logScreenView(screenName: name, screenClass: name);
    } catch (_) {}
  }

  /// L'alerte « place libérée » activée ou retirée sur un tournage complet.
  Future<void> logSeatAlert({
    required int episodeId,
    int? showId,
    required bool on,
  }) async {
    try {
      await _analytics?.logEvent(
        name: on ? 'seat_alert_on' : 'seat_alert_off',
        parameters: {
          'episode_id': episodeId,
          if (showId != null) 'show_id': showId,
        },
      );
    } catch (_) {}
  }

  /// Une valeur de propriété utilisateur : 36 caractères au plus (Firebase).
  static String _prop(String v) => v.length > 36 ? v.substring(0, 36) : v;

  /// D'où vient la personne (premier contact), en propriétés utilisateur :
  /// toutes ses actions suivantes se filtrent par canal dans Firebase.
  /// À déclarer comme dimensions personnalisées dans GA4.
  Future<void> setAcquisitionProperties({
    required String source,
    required String medium,
    String? campaign,
  }) async {
    try {
      await _analytics?.setUserProperty(
          name: 'acq_source', value: _prop(source));
      await _analytics?.setUserProperty(
          name: 'acq_medium', value: _prop(medium));
      await _analytics?.setUserProperty(
          name: 'acq_campaign',
          value: campaign == null ? null : _prop(campaign));
    } catch (_) {}
  }

  /// Un contact attribué : l'installation, ou un lien marqué ouvert dans
  /// l'app.
  Future<void> logAcquisition({
    required String source,
    required String medium,
    String? campaign,
    String? content,
    required String via,
    required bool firstTouch,
  }) async {
    try {
      await _analytics?.logEvent(
        name: 'acquisition',
        parameters: {
          'source': source,
          'medium': medium,
          if (campaign != null) 'campaign': campaign,
          if (content != null) 'content': content,
          'via': via,
          'first_touch': firstTouch ? 1 : 0,
        },
      );
    } catch (_) {}
  }

  /// Inscription réussie (`sign_up` standard). `method` : email, google,
  /// apple.
  Future<void> logSignUp(String method) async {
    try {
      await _analytics?.logSignUp(signUpMethod: method);
    } catch (_) {}
  }

  /// Connexion réussie (`login` standard).
  Future<void> logLogin(String method) async {
    try {
      await _analytics?.logLogin(loginMethod: method);
    } catch (_) {}
  }

  /// Un lien partagé (`share` standard) : `content_type` dit quoi
  /// (`episode`, `cp_link`…), `item_id` lequel, `method` le canal choisi
  /// quand le téléphone le dit (Android).
  Future<void> logShare({
    required String contentType,
    required String itemId,
    String method = 'share_sheet',
  }) async {
    try {
      await _analytics?.logShare(
        contentType: contentType,
        itemId: itemId,
        method: method,
      );
    } catch (_) {}
  }
}

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  try {
    return AnalyticsService(FirebaseAnalytics.instance);
  } catch (_) {
    // Firebase not initialized (missing GoogleService-Info.plist / google-services.json)
    return AnalyticsService(null);
  }
});
