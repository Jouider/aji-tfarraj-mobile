import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/app/analytics/ticket_analytics_tracker.dart';
import 'package:aji_tfarraj/features/auth/domain/user.dart';
import 'package:aji_tfarraj/features/tickets/domain/ticket.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Records what would have gone to Google Analytics.
class _RecordingAnalytics extends AnalyticsService {
  _RecordingAnalytics() : super(null);

  final events = <String>[];
  final params = <Map<String, Object>>[];

  @override
  Future<void> logTicketGenerated({
    required int ticketId,
    required int showId,
    required int seats,
  }) async {
    events.add('ticket_generated:$ticketId');
    params.add({'ticket_id': ticketId, 'show_id': showId, 'seats': seats});
  }

  @override
  Future<void> logCheckinSuccess({
    required int ticketId,
    required int showId,
    required int seats,
  }) async {
    events.add('checkin_success:$ticketId');
    params.add({'ticket_id': ticketId, 'show_id': showId, 'seats': seats});
  }
}

final _now = DateTime.utc(2026, 12, 5, 12);

Ticket _ticket(
  int id, {
  DateTime? generatedAt,
  DateTime? checkedInAt,
  int showId = 42,
}) =>
    Ticket.fromJson({
      'id': id,
      'reservation_id': 100 + id,
      'ticket_code': 'AT-2026-00000$id',
      'qr_token': 'token-$id',
      'generated_at': (generatedAt ?? _now.subtract(const Duration(hours: 1)))
          .toIso8601String(),
      'checked_in_at': checkedInAt?.toIso8601String(),
      'created_at': _now.toIso8601String(),
      'updated_at': _now.toIso8601String(),
      'reservation': {
        'id': 100 + id,
        'show_id': showId,
        'seats': 2,
        'status': 'approved',
      },
    });

User _user({
  String? role,
  bool chargePublic = false,
  bool staffPay = false,
}) =>
    User(
      id: 7,
      name: 'Test',
      email: 'test@example.com',
      createdAt: _now,
      updatedAt: _now,
      role: role,
      chargePublicEnabled: chargePublic,
      staffPay: staffPay,
    );

void main() {
  group('AnalyticsService.analyticsRole', () {
    test('a plain account is a client', () {
      expect(AnalyticsService.analyticsRole(_user()), 'client');
      expect(AnalyticsService.analyticsRole(_user(role: 'client')), 'client');
    });

    test('chargé public by role or by capability', () {
      expect(AnalyticsService.analyticsRole(_user(role: 'charge_public')),
          'charge_public');
      expect(AnalyticsService.analyticsRole(_user(chargePublic: true)),
          'charge_public');
    });

    test('staff, admin, scanner and paid posts are staff — staff wins', () {
      for (final role in ['staff', 'admin', 'scanner']) {
        expect(AnalyticsService.analyticsRole(_user(role: role)), 'staff');
      }
      expect(AnalyticsService.analyticsRole(_user(staffPay: true)), 'staff');
      expect(
        AnalyticsService.analyticsRole(
            _user(role: 'staff', chargePublic: true)),
        'staff',
      );
    });
  });

  group('TicketAnalyticsTracker', () {
    late _RecordingAnalytics analytics;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      analytics = _RecordingAnalytics();
    });

    test('ticket_generated is sent once per ticket, for every ticket', () {
      final tracker = TicketAnalyticsTracker(analytics, prefs: prefs);
      final tickets = [_ticket(1), _ticket(2)];

      tracker.track(tickets, _now);
      tracker.track(tickets, _now);

      expect(analytics.events, ['ticket_generated:1', 'ticket_generated:2']);
    });

    test('the memory survives a restart of the app', () {
      TicketAnalyticsTracker(analytics, prefs: prefs).track([_ticket(1)], _now);
      TicketAnalyticsTracker(analytics, prefs: prefs)
          .track([_ticket(1), _ticket(3)], _now);

      expect(analytics.events, ['ticket_generated:1', 'ticket_generated:3']);
    });

    test('checkin_success is sent once, when the scan is first seen', () {
      final tracker = TicketAnalyticsTracker(analytics, prefs: prefs);

      tracker.track([_ticket(1)], _now);
      final scanned =
          _ticket(1, checkedInAt: _now.subtract(const Duration(minutes: 5)));
      tracker.track([scanned], _now);
      tracker.track([scanned], _now);

      expect(analytics.events, ['ticket_generated:1', 'checkin_success:1']);
    });

    test('old history is not sent again after a reinstall', () {
      final old = _now.subtract(const Duration(days: 30));
      TicketAnalyticsTracker(analytics, prefs: prefs)
          .track([_ticket(1, generatedAt: old, checkedInAt: old)], _now);

      expect(analytics.events, isEmpty);
    });

    test('no ticket code is sent, and show_id comes from the reservation', () {
      TicketAnalyticsTracker(analytics, prefs: prefs)
          .track([_ticket(1, showId: 9)], _now);

      expect(analytics.params.single, {
        'ticket_id': 1,
        'show_id': 9,
        'seats': 2,
      });
    });

    test('works without SharedPreferences, for this run only', () {
      final tracker = TicketAnalyticsTracker(analytics);
      tracker.track([_ticket(1)], _now);
      tracker.track([_ticket(1)], _now);

      expect(analytics.events, ['ticket_generated:1']);
    });
  });
}
