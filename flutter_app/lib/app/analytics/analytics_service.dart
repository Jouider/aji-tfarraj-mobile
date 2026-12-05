import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Central analytics service — thin wrapper around FirebaseAnalytics.
/// The 5 events of the Trello card, plus `reserve_error`.
class AnalyticsService {
  final FirebaseAnalytics? _analytics;

  AnalyticsService(this._analytics);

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
}

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  try {
    return AnalyticsService(FirebaseAnalytics.instance);
  } catch (_) {
    // Firebase not initialized (missing GoogleService-Info.plist / google-services.json)
    return AnalyticsService(null);
  }
});
