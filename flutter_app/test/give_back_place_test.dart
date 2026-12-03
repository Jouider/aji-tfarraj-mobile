import 'package:aji_tfarraj/app/copywriting/reservation_copy.dart';
import 'package:aji_tfarraj/app/copywriting/ticket_copy.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:aji_tfarraj/features/notifications/data/notification_repository.dart'
    show sharedPreferencesProvider;
import 'package:aji_tfarraj/features/reservation/reservation_detail_screen.dart';
import 'package:aji_tfarraj/features/reservations/data/reservations_repository.dart';
import 'package:aji_tfarraj/features/reservations/domain/reservation.dart';
import 'package:aji_tfarraj/features/reservations/presentation/give_back_sheet.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';
import 'package:aji_tfarraj/features/support/data/support_service.dart';
import 'package:aji_tfarraj/features/ticket/ticket_screen.dart';
import 'package:aji_tfarraj/features/tickets/data/ticket_repository.dart';
import 'package:aji_tfarraj/features/tickets/domain/ticket.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Someone who can no longer come can say so, from the ticket or from the
/// reservation, until the recording starts. The team then counts right and
/// the seat goes to the waiting list.

final _start = DateTime(2026, 12, 9, 15, 0);
final _daysBefore = DateTime(2026, 12, 3, 12, 30);
final _started = _start.add(const Duration(minutes: 5));

Show _show() => Show(
      id: 7,
      title: 'Starlight',
      titleAr: 'ستارلايت',
      channel: '2M',
      isActive: true,
      city: 'Casablanca',
      capacity: 300,
      reservedSeats: 120,
      startsAt: _start,
    );

Reservation _reservation(String status, {DateTime? checkedInAt}) {
  return Reservation(
    id: 22036,
    userId: 1,
    showId: 7,
    seats: 1,
    status: status,
    createdAt: DateTime(2026, 12, 1, 10),
    expiresAt: status == 'pending_review' ? DateTime(2026, 12, 5, 18) : null,
    show: _show(),
    ticket: status == 'approved' || status == 'checked_in'
        ? _ticket(checkedInAt: checkedInAt)
        : null,
  );
}

Ticket _ticket({DateTime? checkedInAt}) => Ticket(
      id: 1,
      reservationId: 22036,
      ticketCode: 'AT-2026-010225',
      qrToken: 'qr-22036',
      checkedInAt: checkedInAt,
      reservationInfo: TicketReservationInfo(
        id: 22036,
        showId: 7,
        seats: 1,
        status: 'approved',
        show: _show(),
      ),
    );

class _Reservations extends MyReservationsNotifier {
  final List<int> cancelled = [];
  Object? refuseWith;

  @override
  Future<List<Reservation>> build() async => const [];

  @override
  Future<void> cancelReservation(int id) async {
    final error = refuseWith;
    if (error != null) throw error;
    cancelled.add(id);
  }
}

class _Tickets extends MyTicketsNotifier {
  _Tickets(this.initial);

  final List<Ticket> initial;
  final List<int> forgotten = [];

  @override
  Future<TicketsState> build() async => TicketsState(tickets: initial);

  @override
  Future<void> refresh() async {}

  @override
  Future<void> syncCheckIn(Ticket ticket) async {}

  @override
  Future<void> forgetReservation(int reservationId) async {
    forgotten.add(reservationId);
    // Not loaded yet when the reservation screen is the only one open.
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(tickets: [
      for (final t in current.tickets)
        if (t.reservationId != reservationId) t,
    ]));
  }
}

/// The ticket only reads the holder's name and photo.
class _FakeAuth extends StateNotifier<AuthState> implements AuthNotifier {
  _FakeAuth() : super(const AuthState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Setup {
  _Setup(this.reservations, this.tickets);
  final _Reservations reservations;
  final _Tickets tickets;
}

Future<_Setup> _pump(
  WidgetTester tester,
  Widget screen, {
  required Reservation reservation,
  required DateTime now,
  AppLocale locale = AppLocale.fr,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await initializeDateFormatting('fr_FR', null);
  await initializeDateFormatting('ar', null);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  // What the server says about the reservation: cancelled once it agreed.
  final reservations = _Reservations();
  final tickets = _Tickets([
    if (reservation.ticket != null) reservation.ticket!,
  ]);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      myReservationsProvider.overrideWith(() => reservations),
      myTicketsProvider.overrideWith(() => tickets),
      reservationDetailProvider.overrideWith((ref, id) async =>
          reservations.cancelled.contains(id)
              ? _reservation('cancelled')
              : reservation),
      reservationClockProvider.overrideWithValue(() => now),
      ticketClockProvider.overrideWithValue(() => now),
      stringsProvider.overrideWithValue(AppStrings(locale)),
      isRtlProvider.overrideWithValue(locale == AppLocale.ar),
      sharedPreferencesProvider.overrideWithValue(prefs),
      supportUnreadProvider.overrideWith((ref) async => 0),
      loginAuthStateProvider.overrideWith((ref) => _FakeAuth()),
    ],
    child: MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection:
              locale == AppLocale.ar ? TextDirection.rtl : TextDirection.ltr,
          child: screen,
        ),
      ),
    ),
  ));
  await tester.pump();
  await tester.pump();
  await tester.pump();
  return _Setup(reservations, tickets);
}

const _detail = ReservationDetailScreen(reservationId: '22036');

void main() {
  const fr = ReservationCopyFr();
  const ticketFr = TicketScreenCopyFr();

  group('who can give the place back', () {
    test('a confirmed seat, until the recording starts', () {
      expect(_reservation('approved').canFreeSeatAt(_daysBefore), isTrue);
      expect(_reservation('approved').canFreeSeatAt(_start), isFalse);
      expect(_reservation('approved').canFreeSeatAt(_started), isFalse);
    });

    test('not once scanned, nor when it is no longer confirmed', () {
      expect(
          _reservation('approved', checkedInAt: _daysBefore)
              .canFreeSeatAt(_daysBefore),
          isFalse);
      for (final status in [
        'pending_review',
        'contacting',
        'checked_in',
        'rejected',
        'cancelled',
        'expired',
      ]) {
        expect(_reservation(status).canFreeSeatAt(_daysBefore), isFalse,
            reason: status);
      }
    });

    test('the ticket says the same', () {
      expect(_ticket().canFreeSeatAt(_daysBefore), isTrue);
      expect(_ticket().canFreeSeatAt(DateTime(2026, 12, 9, 10)), isTrue);
      expect(_ticket().canFreeSeatAt(_started), isFalse);
      expect(_ticket(checkedInAt: _daysBefore).canFreeSeatAt(_daysBefore),
          isFalse);
    });

    test('a refusal is explained in words, not in server English', () {
      expect(giveBackError(fr, ApiException(message: 'x', code: 'RECORDING_STARTED', statusCode: 422)),
          fr.errorStarted);
      expect(
          giveBackError(fr, ApiException(message: 'x', code: 'RESERVATION_NOT_CANCELLABLE', statusCode: 422)),
          fr.errorNotCancellable);
      // An older server refuses without a code.
      expect(giveBackError(fr, ApiException(message: 'x', statusCode: 422)),
          fr.errorNotCancellable);
      expect(giveBackError(fr, ApiException(message: 'x', isNetwork: true)),
          fr.errorGeneric);
      expect(giveBackError(fr, Exception('boom')), fr.errorGeneric);
    });
  });

  group('« Ma réservation »', () {
    testWidgets('approved: the ticket, and a way to say you cannot come',
        (tester) async {
      await _pump(tester, _detail,
          reservation: _reservation('approved'), now: _daysBefore);

      expect(find.text('Starlight'), findsOneWidget);
      expect(find.text('Approuvée'), findsWidgets);
      expect(find.text(fr.inDays(6)), findsOneWidget);
      expect(find.text('Voir mon billet'), findsOneWidget);
      expect(find.text(fr.cantComeTitle), findsOneWidget);
      expect(find.text(fr.cantCome), findsOneWidget);
      expect(find.text('#22036'), findsOneWidget);
    });

    testWidgets('the seat is freed after a confirmation, and it says so',
        (tester) async {
      final setup = await _pump(tester, _detail,
          reservation: _reservation('approved'), now: _daysBefore);

      await tester.ensureVisible(find.text(fr.cantCome));
      await tester.tap(find.text(fr.cantCome));
      await tester.pumpAndSettle();
      expect(find.text(fr.freeSeatTitle), findsOneWidget);

      // Changing your mind changes nothing.
      await tester.tap(find.text(fr.freeSeatKeep));
      await tester.pumpAndSettle();
      expect(setup.reservations.cancelled, isEmpty);

      await tester.tap(find.text(fr.cantCome));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.freeSeatConfirm));
      await tester.pumpAndSettle();

      expect(setup.reservations.cancelled, [22036]);
      expect(setup.tickets.forgotten, [22036]);
      expect(find.text(fr.freeSeatDone), findsOneWidget);
      // The screen reads the reservation again: cancelled, no ticket.
      expect(find.text('Annulée'), findsWidgets);
      expect(find.text(fr.cantCome), findsNothing);
      expect(find.text('Voir mon billet'), findsNothing);
      expect(find.text(fr.discoverShows), findsOneWidget);
    });

    testWidgets('a refusal stays in the sheet, in words', (tester) async {
      final setup = await _pump(tester, _detail,
          reservation: _reservation('approved'), now: _daysBefore);
      setup.reservations.refuseWith = ApiException(
          message: 'The recording has already started',
          code: 'RECORDING_STARTED',
          statusCode: 422);

      await tester.ensureVisible(find.text(fr.cantCome));
      await tester.tap(find.text(fr.cantCome));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.freeSeatConfirm));
      await tester.pumpAndSettle();

      expect(find.text(fr.errorStarted), findsOneWidget);
      expect(find.text(fr.freeSeatTitle), findsOneWidget);
      expect(setup.tickets.forgotten, isEmpty);
    });

    testWidgets('once the recording has started, no more way to cancel',
        (tester) async {
      await _pump(tester, _detail,
          reservation: _reservation('approved'), now: _started);

      expect(find.text('Voir mon billet'), findsOneWidget);
      expect(find.text(fr.cantCome), findsNothing);
    });

    testWidgets('pending: where it stands, and how to withdraw it',
        (tester) async {
      final setup = await _pump(tester, _detail,
          reservation: _reservation('pending_review'), now: _daysBefore);

      for (final step in fr.steps) {
        expect(find.text(step), findsOneWidget);
      }
      expect(find.text(fr.expiresOn('05/12/2026 18:00')), findsOneWidget);

      await tester.ensureVisible(find.text(fr.cancelRequest));
      await tester.tap(find.text(fr.cancelRequest));
      await tester.pumpAndSettle();
      expect(find.text(fr.cancelRequestTitle), findsOneWidget);
      await tester.tap(find.text(fr.cancelRequest).last);
      await tester.pumpAndSettle();

      expect(setup.reservations.cancelled, [22036]);
      expect(find.text(fr.cancelRequestDone), findsOneWidget);
    });

    testWidgets('in Arabic, the status is in Arabic', (tester) async {
      await _pump(tester, _detail,
          reservation: _reservation('approved'),
          now: _daysBefore,
          locale: AppLocale.ar);

      expect(find.text('تمت الموافقة'), findsWidgets);
      expect(find.text('Approuvée'), findsNothing);
    });

    group('holds on small phones, big text and Arabic', () {
      final sizes = {
        'small phone': const Size(320, 568),
        'regular phone': const Size(390, 844),
      };
      for (final locale in AppLocale.values) {
        for (final size in sizes.entries) {
          for (final status in ['pending_review', 'approved', 'rejected']) {
            testWidgets('${locale.name}, ${size.key}, $status',
                (tester) async {
              await _pump(tester, _detail,
                  reservation: _reservation(status),
                  now: _daysBefore,
                  locale: locale,
                  size: size.value,
                  textScale: 1.3);
              expect(tester.takeException(), isNull);
            });
          }
        }
      }
    });
  });

  group('the ticket', () {
    testWidgets('says « Je ne peux plus venir » before the recording',
        (tester) async {
      final setup = await _pump(tester, const TicketScreen(),
          reservation: _reservation('approved'), now: _daysBefore);

      expect(find.text(ticketFr.seeReservation), findsOneWidget);
      await tester.ensureVisible(find.text(fr.cantCome));
      await tester.tap(find.text(fr.cantCome));
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.freeSeatConfirm));
      await tester.pumpAndSettle();

      expect(setup.reservations.cancelled, [22036]);
      expect(find.text(fr.freeSeatDone), findsOneWidget);
      // The ticket is gone from the screen.
      expect(find.text('AT-2026-010225'), findsNothing);
    });

    testWidgets('not once the recording has started', (tester) async {
      await _pump(tester, const TicketScreen(),
          reservation: _reservation('approved'), now: _started);

      expect(find.text(ticketFr.seeReservation), findsOneWidget);
      expect(find.text(fr.cantCome), findsNothing);
    });

    testWidgets('not once scanned at the door', (tester) async {
      await _pump(tester, const TicketScreen(),
          reservation: _reservation('approved', checkedInAt: _daysBefore),
          now: _daysBefore);

      expect(find.text(fr.cantCome), findsNothing);
    });
  });
}
