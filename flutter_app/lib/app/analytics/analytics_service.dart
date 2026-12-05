import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aji_tfarraj/features/auth/domain/user.dart';

/// Central analytics service — thin wrapper around FirebaseAnalytics.
///
/// Rules (docs/analytics.md):
/// - Never send personal data: no ticket code, QR token, name, e-mail or phone.
///   The user id sent is the app's internal numeric id.
/// - `show_id` rides on every show-related event; it is declared in Google
///   Analytics as an event-scoped custom dimension so each show can be read
///   on its own.
/// - `ticket_generated` and `checkin_success` are sent once per ticket: see
///   [TicketAnalyticsTracker].
class AnalyticsService {
  final FirebaseAnalytics? _analytics;

  AnalyticsService(this._analytics);

  /// User property carrying [analyticsRole]. Declared in Google Analytics as a
  /// user-scoped custom dimension.
  static const roleProperty = 'user_role';

  /// The audience segment a user belongs to, as sent to Google Analytics:
  /// `staff`, `charge_public` or `client`.
  ///
  /// Staff wins over chargé public: a staff member who also brings people is
  /// not part of the audience we sell. Scanners, admins and the paid posts
  /// (staff pay, expenses) count as staff.
  static String analyticsRole(User user) {
    if (user.isStaffOrAdmin ||
        user.isScanner ||
        user.staffPay ||
        user.expenses) {
      return 'staff';
    }
    if (user.canUseChargePublicMode) return 'charge_public';
    return 'client';
  }

  /// Ties every following event to [user] (or to nobody after a logout).
  Future<void> setUser(User? user) => _guard(() async {
        await _analytics?.setUserId(id: user?.id.toString());
        await _analytics?.setUserProperty(
          name: roleProperty,
          value: user == null ? null : analyticsRole(user),
        );
      });

  /// User opens a show detail screen.
  Future<void> logViewShow({
    required int showId,
    required String showTitle,
  }) =>
      _log('view_show', {
        'show_id': showId,
        'show_title': showTitle,
      });

  /// User taps "Confirmer la réservation" — before the API call.
  Future<void> logReserveAttempt({
    required int showId,
    required int seats,
  }) =>
      _log('reserve_attempt', {
        'show_id': showId,
        'seats': seats,
      });

  /// API returns a created reservation — reservation submitted successfully.
  Future<void> logReserveSuccess({
    required int showId,
    required int reservationId,
    required int seats,
  }) =>
      _log('reserve_success', {
        'show_id': showId,
        'reservation_id': reservationId,
        'seats': seats,
      });

  /// A ticket is shown to its holder for the first time. Sent once per ticket.
  Future<void> logTicketGenerated({
    required int ticketId,
    required int showId,
    required int seats,
  }) =>
      _log('ticket_generated', {
        'ticket_id': ticketId,
        'show_id': showId,
        'seats': seats,
      });

  /// The app sees a ticket scanned at the door. Sent once per ticket.
  Future<void> logCheckinSuccess({
    required int ticketId,
    required int showId,
    required int seats,
  }) =>
      _log('checkin_success', {
        'ticket_id': ticketId,
        'show_id': showId,
        'seats': seats,
      });

  Future<void> _log(String name, Map<String, Object> parameters) =>
      _guard(() async {
        await _analytics?.logEvent(name: name, parameters: parameters);
      });

  /// Analytics must never break a screen: a missing Firebase config or a
  /// plugin error is logged in debug and otherwise ignored.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('[Analytics] $e');
    }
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
