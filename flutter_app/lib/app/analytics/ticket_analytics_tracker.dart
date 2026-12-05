import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/features/notifications/data/notification_repository.dart'
    show sharedPreferencesProvider;
import 'package:aji_tfarraj/features/tickets/domain/ticket.dart';

/// Sends `ticket_generated` and `checkin_success` exactly once per ticket.
///
/// Before, the ticket screen sent them each time it was opened (and only for
/// the first ticket), so the counts per show were inflated and could not be
/// shown to a partner. Now the ids of the tickets already sent are kept on the
/// device, across launches.
///
/// A new install or a new phone starts with an empty memory. So that it does
/// not send the whole history again, only events younger than [freshness] are
/// sent: a ticket generated, or scanned, more than a week ago is left out.
class TicketAnalyticsTracker {
  static const generatedKey = 'analytics.ticket_generated.sent';
  static const checkinKey = 'analytics.checkin_success.sent';

  /// How old an event may be and still be sent.
  static const freshness = Duration(days: 7);

  /// How many ticket ids are remembered per event, newest kept.
  static const maxRemembered = 500;

  final AnalyticsService _analytics;
  final SharedPreferences? _prefs;
  final Map<String, List<String>> _memory = {};

  TicketAnalyticsTracker(this._analytics, {SharedPreferences? prefs})
      : _prefs = prefs;

  /// Sends what has not been sent yet for [tickets], seen at [now].
  void track(Iterable<Ticket> tickets, DateTime now) {
    for (final ticket in tickets) {
      if (_isFresh(ticket.generatedAt ?? ticket.createdAt, now) &&
          _markSent(generatedKey, ticket.id)) {
        _analytics.logTicketGenerated(
          ticketId: ticket.id,
          showId: _showId(ticket),
          seats: ticket.seats,
        );
      }

      final checkedInAt = ticket.checkedInAt;
      if (checkedInAt != null &&
          _isFresh(checkedInAt, now) &&
          _markSent(checkinKey, ticket.id)) {
        _analytics.logCheckinSuccess(
          ticketId: ticket.id,
          showId: _showId(ticket),
          seats: ticket.seats,
        );
      }
    }
  }

  /// The reservation always carries the show id, even when the show itself
  /// was not embedded in the response.
  static int _showId(Ticket ticket) =>
      ticket.reservationInfo?.showId ?? ticket.show?.id ?? 0;

  /// No date at all: we cannot tell its age, so it is sent (once).
  static bool _isFresh(DateTime? at, DateTime now) =>
      at == null || now.difference(at) <= freshness;

  /// Records [ticketId] for [key]; false when it was already there.
  bool _markSent(String key, int ticketId) {
    final sent = _memory[key] ??= List.of(_prefs?.getStringList(key) ?? []);
    final id = ticketId.toString();
    if (sent.contains(id)) return false;

    sent.add(id);
    if (sent.length > maxRemembered) {
      sent.removeRange(0, sent.length - maxRemembered);
    }
    _prefs?.setStringList(key, sent);
    return true;
  }
}

final ticketAnalyticsTrackerProvider = Provider<TicketAnalyticsTracker>((ref) {
  SharedPreferences? prefs;
  try {
    prefs = ref.watch(sharedPreferencesProvider);
  } catch (_) {
    // Not overridden (some widget tests): remember for this run only.
  }
  return TicketAnalyticsTracker(
    ref.watch(analyticsServiceProvider),
    prefs: prefs,
  );
});
