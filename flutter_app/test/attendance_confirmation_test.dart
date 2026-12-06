import 'package:aji_tfarraj/app/copywriting/attendance_copy.dart';
import 'package:aji_tfarraj/app/copywriting/reservation_copy.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:aji_tfarraj/features/auth/domain/user.dart';
import 'package:aji_tfarraj/features/notifications/data/notification_repository.dart'
    show sharedPreferencesProvider;
import 'package:aji_tfarraj/features/reservation/reservation_detail_screen.dart';
import 'package:aji_tfarraj/features/reservations/data/reservations_repository.dart';
import 'package:aji_tfarraj/features/reservations/domain/attendance.dart';
import 'package:aji_tfarraj/features/reservations/domain/reservation.dart';
import 'package:aji_tfarraj/features/reservations/presentation/attendance_widgets.dart';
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

/// « Je viens / Je ne viens plus » the day before: « Je viens » confirms the
/// seat, « Je ne viens plus » frees it for the waiting list. On the waiting
/// list, a freed seat is offered and « Je viens » takes it.

final _start = DateTime(2026, 12, 9, 20, 0);
final _dayBefore = DateTime(2026, 12, 8, 19, 0);

const _shuttle = ShuttleInfo(
  pickupPoint: 'Place Mohammed V',
  pickupPointAr: 'ساحة محمد الخامس',
  returnPoint: 'Hay Hassani',
);

Show _show() => Show(
      id: 7,
      title: 'Starlight',
      isActive: true,
      city: 'Casablanca',
      capacity: 300,
      reservedSeats: 120,
      startsAt: _start,
    );

ReservationAttendance _ask() => ReservationAttendance(
      canConfirm: true,
      confirmOpensAt: DateTime(2026, 12, 8),
      shuttle: _shuttle,
    );

ReservationAttendance _confirmed() => ReservationAttendance(
      confirmedAt: DateTime(2026, 12, 8, 19, 1),
      confirmOpensAt: DateTime(2026, 12, 8),
      shuttle: _shuttle,
    );

Reservation _approved(ReservationAttendance? attendance) => Reservation(
      id: 22036,
      userId: 1,
      showId: 7,
      seats: 1,
      status: 'approved',
      createdAt: DateTime(2026, 12, 1, 10),
      show: _show(),
      attendance: attendance,
      ticket: _ticket(attendance),
    );

Reservation _waiting({bool offered = true, String waitlist = 'waiting'}) =>
    Reservation(
      id: 22040,
      userId: 1,
      showId: 7,
      seats: 1,
      status: 'pending_review',
      createdAt: DateTime(2026, 12, 1, 10),
      show: _show(),
      waitlist: waitlist,
      attendance: ReservationAttendance(
        canConfirm: waitlist == 'waiting',
        seatOffered: offered,
      ),
    );

Ticket _ticket(ReservationAttendance? attendance) => Ticket(
      id: 1,
      reservationId: 22036,
      ticketCode: 'AT-2026-010225',
      qrToken: 'qr-22036',
      reservationInfo: TicketReservationInfo(
        id: 22036,
        showId: 7,
        seats: 1,
        status: 'approved',
        show: _show(),
        attendance: attendance,
      ),
    );

class _Reservations extends MyReservationsNotifier {
  _Reservations(this.onConfirm);

  final Reservation Function(int id) onConfirm;
  final List<int> confirmed = [];
  final List<int> cancelled = [];
  Object? refuseWith;

  @override
  Future<List<Reservation>> build() async => const [];

  @override
  Future<Reservation> confirmComing(int id) async {
    final error = refuseWith;
    if (error != null) throw error;
    confirmed.add(id);
    return onConfirm(id);
  }

  @override
  Future<void> cancelReservation(int id) async => cancelled.add(id);
}

class _Tickets extends MyTicketsNotifier {
  _Tickets(this.initial);

  final List<Ticket> initial;

  @override
  Future<TicketsState> build() async => TicketsState(tickets: initial);

  @override
  Future<void> refresh() async {}

  @override
  Future<void> syncCheckIn(Ticket ticket) async {}

  @override
  Future<void> forgetReservation(int reservationId) async {}
}

class _FakeAuth extends StateNotifier<AuthState> implements AuthNotifier {
  _FakeAuth([User? user]) : super(AuthState(user: user));

  @override
  Future<void> refreshUser() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

User _member(UserReliability reliability) => User(
      id: 1,
      name: 'Salma Idrissi',
      email: 'member@example.test',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
      reliability: reliability,
    );

Future<_Reservations> _pump(
  WidgetTester tester,
  Widget screen, {
  required Reservation reservation,
  Reservation Function(int id)? afterConfirm,
  DateTime? now,
  AppLocale locale = AppLocale.fr,
  Size size = const Size(390, 844),
  double textScale = 1,
  User? user,
}) async {
  await initializeDateFormatting('fr_FR', null);
  await initializeDateFormatting('ar', null);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  var current = reservation;
  final reservations = _Reservations((id) {
    current = afterConfirm?.call(id) ?? current;
    return current;
  });
  final at = now ?? _dayBefore;

  await tester.pumpWidget(ProviderScope(
    overrides: [
      myReservationsProvider.overrideWith(() => reservations),
      myTicketsProvider.overrideWith(() => _Tickets([
            if (reservation.ticket != null) reservation.ticket!,
          ])),
      reservationDetailProvider.overrideWith((ref, id) async => current),
      reservationClockProvider.overrideWithValue(() => at),
      ticketClockProvider.overrideWithValue(() => at),
      stringsProvider.overrideWithValue(AppStrings(locale)),
      isRtlProvider.overrideWithValue(locale == AppLocale.ar),
      sharedPreferencesProvider.overrideWithValue(prefs),
      supportUnreadProvider.overrideWith((ref) async => 0),
      loginAuthStateProvider.overrideWith((ref) => _FakeAuth(user)),
    ],
    child: MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: size, textScaler: TextScaler.linear(textScale)),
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
  return reservations;
}

const _detail = ReservationDetailScreen(reservationId: '22036');
const _offeredDetail = ReservationDetailScreen(reservationId: '22040');

void main() {
  const c = AttendanceCopyFr();
  const res = ReservationCopyFr();

  group('the model', () {
    test('reads what the server sends, and survives an older server', () {
      final r = Reservation.fromJson({
        'id': 1,
        'user_id': 1,
        'show_id': 7,
        'status': 'approved',
        'seats': 1,
        'created_at': '2026-12-01T10:00:00+00:00',
        'ticket': {
          'id': 3,
          'reservation_id': 1,
          'ticket_code': 'AT-1',
          'qr_token': 'qr',
        },
        'attendance': {
          'can_confirm': true,
          'confirmed_at': null,
          'confirm_opens_at': '2026-12-08T00:00:00+00:00',
          'seat_offered': false,
          'shuttle': {
            'pickup_point': 'Place Mohammed V',
            'pickup_point_ar': null,
            'pickup_at': '2026-12-09T17:30:00+00:00',
            'return_point': null,
            'return_point_ar': null,
          },
        },
      });

      expect(r.attendance!.canConfirm, isTrue);
      expect(r.attendance!.isConfirmed, isFalse);
      expect(r.attendance!.shuttle!.pickupName(true), 'Place Mohammed V');
      expect(r.attendance!.shuttle!.hasReturn, isFalse);
      // The ticket inside the reservation carries it too.
      expect(r.ticket!.attendance!.canConfirm, isTrue);
      // And back: the offline copy of the ticket keeps it.
      final again = Ticket.fromJson(r.ticket!.toJson());
      expect(again.attendance!.shuttle!.pickupAt,
          DateTime.parse('2026-12-09T17:30:00+00:00'));

      final old = Reservation.fromJson({
        'id': 1,
        'user_id': 1,
        'show_id': 7,
        'status': 'approved',
        'created_at': '2026-12-01T10:00:00+00:00',
      });
      expect(old.attendance, isNull);
      expect(attendancePromptFor(old), isNull);
    });

    test('an empty shuttle is no shuttle', () {
      expect(ShuttleInfo.fromJson({'pickup_point': ' ', 'return_point': null}),
          isNull);
    });

    test('the profile says the rule', () {
      final u = User.fromJson({
        'id': 1,
        'name': 'Salma',
        'email': 'member@example.test',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
        'reliability': {
          'priority_reduced': true,
          'absences': 2,
          'absences_limit': 2,
          'presence_bonus': 10,
        },
      });
      expect(u.reliability!.priorityReduced, isTrue);
      expect(u.reliability!.presenceBonus, 10);
      expect(User.fromJson(u.toJson()).reliability!.absences, 2);
    });

    test('what is asked, when', () {
      expect(attendancePromptFor(_approved(_ask())), AttendancePrompt.ask);
      expect(attendancePromptFor(_approved(_confirmed())),
          AttendancePrompt.confirmed);
      // Too early: the server says not yet.
      expect(
          attendancePromptFor(_approved(
              ReservationAttendance(confirmOpensAt: DateTime(2026, 12, 8)))),
          isNull);
      expect(attendancePromptFor(_waiting()), AttendancePrompt.offered);
      expect(attendancePromptFor(_waiting(offered: false)),
          AttendancePrompt.dayOf);
      // Already said « Je viens » on the waiting list.
      expect(attendancePromptFor(_waiting(waitlist: 'coming')), isNull);
    });

    test('when, in words', () {
      expect(attendanceWhen(c, _start, _dayBefore), 'Demain à 20:00');
      expect(attendanceWhen(c, _start, DateTime(2026, 12, 9, 9)),
          'Aujourd\'hui à 20:00');
      expect(attendanceWhen(c, _start, DateTime(2026, 12, 5, 9)),
          'Le 9/12 à 20:00');
      expect(attendanceWhen(c, null, _dayBefore), isNull);
    });

    test('a refusal is explained in words', () {
      expect(
          attendanceError(
              c,
              ApiException(
                  message: 'x',
                  code: 'CONFIRMATION_NOT_OPEN',
                  statusCode: 422)),
          c.errorNotOpen);
      expect(
          attendanceError(
              c,
              ApiException(
                  message: 'x', code: 'RECORDING_STARTED', statusCode: 422)),
          c.errorStarted);
      expect(attendanceError(c, ApiException(message: 'x', statusCode: 422)),
          c.errorNotConfirmable);
      expect(attendanceError(c, Exception('boom')), c.errorGeneric);
    });
  });

  group('« Ma réservation », the day before', () {
    testWidgets('« Je viens » confirms, and the card says so', (tester) async {
      final reservations = await _pump(tester, _detail,
          reservation: _approved(_ask()),
          afterConfirm: (_) => _approved(_confirmed()));

      expect(find.text(c.askTitle('Demain à 20:00')), findsOneWidget);
      expect(find.text('Départ : Place Mohammed V'), findsOneWidget);
      expect(find.text('Retour : Hay Hassani'), findsOneWidget);
      // The card asks; the old « Je ne peux plus venir » card steps aside.
      expect(find.text(res.cantComeTitle), findsNothing);

      await tester.ensureVisible(find.byKey(const ValueKey('attendance-yes')));
      await tester.tap(find.byKey(const ValueKey('attendance-yes')));
      await tester.pumpAndSettle();

      expect(reservations.confirmed, [22036]);
      expect(find.text(c.confirmedDone), findsOneWidget);
      expect(find.text(c.confirmedTitle('Demain à 20:00')), findsOneWidget);
      expect(find.text(c.askTitle('Demain à 20:00')), findsNothing);
    });

    testWidgets('« Je ne viens plus » frees the seat', (tester) async {
      final reservations =
          await _pump(tester, _detail, reservation: _approved(_ask()));

      await tester.ensureVisible(find.byKey(const ValueKey('attendance-no')));
      await tester.tap(find.byKey(const ValueKey('attendance-no')));
      await tester.pumpAndSettle();
      expect(find.text(res.freeSeatTitle), findsOneWidget);
      await tester.tap(find.text(res.freeSeatConfirm));
      await tester.pumpAndSettle();

      expect(reservations.cancelled, [22036]);
      expect(reservations.confirmed, isEmpty);
    });

    testWidgets('a refusal stays in the card, in words', (tester) async {
      final reservations =
          await _pump(tester, _detail, reservation: _approved(_ask()));
      reservations.refuseWith = ApiException(
          message: 'x', code: 'RECORDING_STARTED', statusCode: 422);

      await tester.ensureVisible(find.byKey(const ValueKey('attendance-yes')));
      await tester.tap(find.byKey(const ValueKey('attendance-yes')));
      await tester.pumpAndSettle();

      expect(find.text(c.errorStarted), findsOneWidget);
    });

    testWidgets('before the day before: no question, the shuttle all the same',
        (tester) async {
      await _pump(tester, _detail,
          reservation: _approved(ReservationAttendance(
              confirmOpensAt: DateTime(2026, 12, 8), shuttle: _shuttle)),
          now: DateTime(2026, 12, 3, 12));

      expect(find.byKey(const ValueKey('attendance-yes')), findsNothing);
      expect(find.text(res.cantComeTitle), findsOneWidget);
      expect(find.text('Départ : Place Mohammed V'), findsOneWidget);
    });

    testWidgets('an older server: as before', (tester) async {
      await _pump(tester, _detail, reservation: _approved(null));

      expect(find.byKey(const ValueKey('attendance-yes')), findsNothing);
      expect(find.text(res.cantCome), findsOneWidget);
    });

    testWidgets('in Arabic', (tester) async {
      await _pump(tester, _detail,
          reservation: _approved(_ask()), locale: AppLocale.ar);

      const ar = AttendanceCopyAr();
      expect(find.text(ar.yes), findsOneWidget);
      expect(find.text(ar.no), findsOneWidget);
      expect(find.text('الانطلاق: ساحة محمد الخامس'), findsOneWidget);
    });
  });

  group('the waiting list', () {
    testWidgets('a seat offered: « Je viens » takes it', (tester) async {
      final reservations = await _pump(tester, _offeredDetail,
          reservation: _waiting(),
          afterConfirm: (_) => _waiting(waitlist: 'coming'));

      expect(find.text(c.offeredTitle), findsOneWidget);
      expect(find.byKey(const ValueKey('attendance-no')), findsNothing);

      await tester.ensureVisible(find.byKey(const ValueKey('attendance-yes')));
      await tester.tap(find.byKey(const ValueKey('attendance-yes')));
      await tester.pumpAndSettle();

      expect(reservations.confirmed, [22040]);
      expect(find.text(c.offeredDone), findsOneWidget);
      expect(find.text(c.offeredTitle), findsNothing);
    });
  });

  group('the ticket', () {
    testWidgets('asks under the ticket, the day before', (tester) async {
      final reservations = await _pump(tester, const TicketScreen(),
          reservation: _approved(_ask()));

      expect(find.text(c.askTitle('Demain à 20:00')), findsOneWidget);
      // The card says « Je ne viens plus »: not twice.
      expect(find.text(res.cantCome), findsNothing);

      await tester.ensureVisible(find.byKey(const ValueKey('attendance-yes')));
      await tester.tap(find.byKey(const ValueKey('attendance-yes')));
      await tester.pumpAndSettle();
      expect(reservations.confirmed, [22036]);
    });

    testWidgets('nothing once the recording has started', (tester) async {
      await _pump(tester, const TicketScreen(),
          reservation: _approved(_ask()),
          now: _start.add(const Duration(minutes: 5)));

      expect(find.byKey(const ValueKey('attendance-yes')), findsNothing);
    });
  });

  group('reliability', () {
    testWidgets('a reduced priority is said, with the way back',
        (tester) async {
      await _pump(
        tester,
        const Scaffold(body: ReliabilityBanner(onlyWhenReduced: true)),
        reservation: _approved(null),
        user: _member(const UserReliability(
            priorityReduced: true,
            absences: 2,
            absencesLimit: 2,
            presenceBonus: 10)),
      );

      expect(find.text(c.reducedTitle), findsOneWidget);
      expect(find.text(c.reducedBody(2)), findsOneWidget);
      expect(find.text(c.presenceBonus(10)), findsOneWidget);
    });

    testWidgets('otherwise nothing in the list, the bonus on the points',
        (tester) async {
      final fine = _member(const UserReliability(
          absences: 1, absencesLimit: 2, presenceBonus: 10));

      await _pump(
        tester,
        const Scaffold(body: ReliabilityBanner(onlyWhenReduced: true)),
        reservation: _approved(null),
        user: fine,
      );
      expect(find.text(c.reducedTitle), findsNothing);
      expect(find.text(c.presenceBonus(10)), findsNothing);

      await _pump(
        tester,
        const Scaffold(body: ReliabilityBanner()),
        reservation: _approved(null),
        user: fine,
      );
      expect(find.text(c.presenceBonus(10)), findsOneWidget);
      expect(find.text(c.absencesSoFar(1, 2)), findsOneWidget);
    });
  });

  group('holds on small phones, big text and Arabic', () {
    for (final locale in AppLocale.values) {
      for (final reservation in [_approved(_ask()), _approved(_confirmed())]) {
        testWidgets('${locale.name}, ${reservation.attendance!.isConfirmed}',
            (tester) async {
          await _pump(tester, _detail,
              reservation: reservation,
              locale: locale,
              size: const Size(320, 568),
              textScale: 1.3);
          expect(tester.takeException(), isNull);

          await _pump(tester, const TicketScreen(),
              reservation: reservation,
              locale: locale,
              size: const Size(320, 568),
              textScale: 1.3);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
