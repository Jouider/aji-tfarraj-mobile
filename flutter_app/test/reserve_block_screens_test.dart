import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/ads/data/ads_service.dart';
import 'package:aji_tfarraj/features/ads/domain/ads_config.dart';
import 'package:aji_tfarraj/features/auth/data/auth_repository.dart';
import 'package:aji_tfarraj/features/auth/domain/user.dart';
import 'package:aji_tfarraj/features/notifications/data/notification_repository.dart'
    show sharedPreferencesProvider;
import 'package:aji_tfarraj/features/reservation/reserve_seats_screen.dart';
import 'package:aji_tfarraj/features/reservations/data/reservations_repository.dart';
import 'package:aji_tfarraj/features/reservations/domain/reservation.dart';
import 'package:aji_tfarraj/features/show/show_detail_screen.dart';
import 'package:aji_tfarraj/features/shows/data/shows_repository.dart';
import 'package:aji_tfarraj/features/shows/domain/episode.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';
import 'package:aji_tfarraj/features/tutorials/data/tutorials_repository.dart';
import 'package:aji_tfarraj/features/tutorials/domain/tutorial.dart';

/// Sur les vrais écrans : la raison du blocage se lit AVANT l'appui, le
/// bouton mène à la sortie, et `reserve_error` dit ce qui s'est passé.

const _fr = AppStrings(AppLocale.fr);

final _start = DateTime.now().add(const Duration(days: 4));

Episode _episode() => Episode(
      id: 11,
      title: 'Prime 11',
      startsAt: _start,
      city: 'Casablanca',
      capacity: 300,
      reservedSeats: 120,
      isActive: true,
    );

Show _show() {
  final episode = _episode();
  return Show(
    id: 7,
    title: 'Starlight',
    isActive: true,
    city: 'Casablanca',
    capacity: 300,
    reservedSeats: 120,
    startsAt: _start,
    nextEpisode: episode,
    episodes: [episode],
  );
}

User _user({List<String> missing = const []}) => User(
      id: 1,
      name: 'Salma',
      email: 'salma@example.com',
      profileComplete: missing.isEmpty,
      missingProfileFields: missing,
      dateOfBirth: DateTime(1995, 3, 14),
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

Reservation _reservation({
  required int id,
  required int showId,
  required int episodeId,
  required String status,
  String title = 'Starlight',
}) =>
    Reservation(
      id: id,
      userId: 1,
      showId: showId,
      episodeId: episodeId,
      seats: 1,
      status: status,
      createdAt: DateTime(2026, 12),
      show: Show(
        id: showId,
        title: title,
        isActive: true,
        city: 'Casablanca',
        capacity: 300,
        reservedSeats: 0,
        startsAt: _start,
      ),
    );

class _Analytics extends AnalyticsService {
  _Analytics() : super(null);

  final errors = <String>[];

  @override
  Future<void> logReserveError({
    required String reason,
    required String stage,
    required int showId,
    int? episodeId,
    int? statusCode,
    String? errorCode,
    List<String> missingFields = const [],
  }) async =>
      errors.add('$stage:$reason');
}

class _Reservations extends MyReservationsNotifier {
  _Reservations(this.list);

  List<Reservation> list;
  Object? refuseWith;

  /// What the list holds once the server has spoken.
  List<Reservation>? afterRefusal;

  @override
  Future<List<Reservation>> build() async => list;

  @override
  Future<void> refresh() async {
    if (afterRefusal != null) list = afterRefusal!;
    state = AsyncData(list);
  }

  @override
  Future<Reservation> createReservation({
    required int episodeId,
    String? referralCode,
    int? returnPointId,
    String? returnPointDetail,
    bool returnPointAsked = false,
  }) async {
    throw refuseWith!;
  }
}

class _ShowDetail extends ShowDetailNotifier {
  @override
  Future<Show> build(int id) async => _show();
}

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth(User user)
      : super(AuthState(status: AuthStatus.authenticated, user: user));

  @override
  Future<void> refreshUser() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Setup {
  _Setup(this.analytics, this.reservations, this.router);
  final _Analytics analytics;
  final _Reservations reservations;
  final GoRouter router;
}

Future<_Setup> _pump(
  WidgetTester tester, {
  required String at,
  User? user,
  List<Reservation> reservations = const [],
}) async {
  await initializeDateFormatting('fr_FR', null);
  // Large : la police des tests donne à chaque lettre la largeur d'un em.
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  final analytics = _Analytics();
  final mine = _Reservations(reservations);
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: '/show/:id',
        builder: (_, state) =>
            ShowDetailScreen(showId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/show/:id/episode/:eid/reserve',
        builder: (_, state) => ReserveSeatsScreen(
          showId: state.pathParameters['id']!,
          episodeId: state.pathParameters['eid'],
        ),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (_, __) => const Text('écran profil'),
      ),
      GoRoute(
        path: '/reservation/:id',
        builder: (_, state) =>
            Text('réservation ${state.pathParameters['id']}'),
      ),
      GoRoute(
        path: '/my-reservations',
        builder: (_, __) => const Text('mes réservations'),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      analyticsServiceProvider.overrideWithValue(analytics),
      myReservationsProvider.overrideWith(() => mine),
      loginAuthStateProvider.overrideWith((ref) => _Auth(user ?? _user())),
      showDetailProvider.overrideWith(_ShowDetail.new),
      stringsProvider.overrideWithValue(_fr),
      isRtlProvider.overrideWithValue(false),
      sharedPreferencesProvider.overrideWithValue(prefs),
      adsConfigProvider.overrideWith((ref) async => AdsConfig.none),
      tutorialsProvider.overrideWith((ref) async => Tutorials.none),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pump();
  await tester.pump();
  await tester.pump();
  return _Setup(analytics, mine, router);
}

void main() {
  group('écran émission', () {
    testWidgets('rien ne bloque : « Réserver maintenant », aucune erreur',
        (tester) async {
      final setup = await _pump(tester, at: '/show/7');
      expect(find.text(_fr.showDetailReserveNow), findsOneWidget);
      expect(setup.analytics.errors, isEmpty);
    });

    testWidgets('profil incomplet : dit avant l\'appui, le bouton y mène',
        (tester) async {
      final setup = await _pump(
        tester,
        at: '/show/7',
        user: _user(missing: ['birthday']),
      );

      expect(find.text(_fr.showDetailReserveNow), findsNothing);
      expect(
        find.textContaining('Complétez votre profil pour réserver'),
        findsOneWidget,
      );
      expect(find.textContaining('Il manque : votre date de naissance.'),
          findsOneWidget);
      expect(setup.analytics.errors, ['precheck:profile_incomplete']);

      await tester.tap(find.text('Compléter mon profil'));
      await tester.pumpAndSettle();
      expect(find.text('écran profil'), findsOneWidget);
    });

    testWidgets('déjà réservé : la barre et la carte mènent à la réservation',
        (tester) async {
      final setup = await _pump(
        tester,
        at: '/show/7',
        reservations: [
          _reservation(id: 90, showId: 7, episodeId: 11, status: 'approved'),
        ],
      );

      expect(find.text(_fr.showDetailReserveNow), findsNothing);
      expect(find.text(_fr.reserveEpisode), findsNothing);
      expect(find.text('Réservé'), findsOneWidget); // la carte de l'épisode
      expect(setup.analytics.errors, ['precheck:already_reserved']);

      await tester.tap(find.text('Voir ma réservation'));
      await tester.pumpAndSettle();
      expect(find.text('réservation 90'), findsOneWidget);
    });
  });

  group('écran de réservation', () {
    testWidgets('même jour : expliqué, rien à confirmer', (tester) async {
      final setup = await _pump(
        tester,
        at: '/show/7/episode/11/reserve',
        reservations: [
          _reservation(
            id: 55,
            showId: 8,
            episodeId: 40,
            status: 'approved',
            title: 'Rachid Show',
          ),
        ],
      );

      expect(
          find.text('Vous avez déjà une émission ce jour-là'), findsOneWidget);
      expect(find.textContaining('« Rachid Show »'), findsOneWidget);
      expect(find.text(_fr.reserveSeatsConfirm), findsNothing);
      expect(setup.analytics.errors, ['precheck:same_day']);

      await tester.tap(find.text('Voir mon autre réservation'));
      await tester.pumpAndSettle();
      expect(find.text('réservation 55'), findsOneWidget);
    });

    testWidgets(
        'refus du serveur : nommé, journalisé, puis vu d\'avance au retour',
        (tester) async {
      final setup = await _pump(tester, at: '/show/7/episode/11/reserve');
      // L'app ne le savait pas : la demande avait été faite ailleurs.
      setup.reservations
        ..refuseWith = ApiException(
          message: 'Vous avez déjà réservé une place pour cet épisode.',
          statusCode: 422,
          body: const {'reserved_seats': 1},
        )
        ..afterRefusal = [
          _reservation(
              id: 91, showId: 7, episodeId: 11, status: 'pending_review'),
        ];

      await tester.tap(find.text(_fr.agreementCheckboxLabel));
      await tester.pump();
      await tester.tap(find.text(_fr.reserveSeatsConfirm));
      await tester.pump();
      await tester.pump();

      // La liste rechargée, le blocage se voit désormais avant l'appui — sans
      // compter deux fois le même échec.
      expect(setup.analytics.errors, ['server:already_reserved']);
      expect(find.text('Vous avez déjà réservé cet épisode'), findsOneWidget);
      expect(find.text(_fr.reserveSeatsConfirm), findsNothing);

      await tester.tap(find.text('Voir ma réservation'));
      await tester.pumpAndSettle();
      expect(find.text('réservation 91'), findsOneWidget);
    });
  });
}
