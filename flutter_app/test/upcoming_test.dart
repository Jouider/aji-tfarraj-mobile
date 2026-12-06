// « Prochaines émissions » et l'alerte quand une place se libère.
//
// Ce qui doit tenir : l'agenda ne montre que des tournages datés, actifs et
// à venir, une seule fois chacun, du plus proche au plus lointain ; la cloche
// suit le compte, revient en arrière si le serveur refuse, et dit pourquoi ;
// la notification « place libérée » ouvre l'épisode prêt à réserver.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aji_tfarraj/app/auth/token_storage.dart';
import 'package:aji_tfarraj/app/copywriting/upcoming_copy.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/app/push/push_router.dart';
import 'package:aji_tfarraj/app/routes.dart';
import 'package:aji_tfarraj/features/campaigns/presentation/campaign_actions.dart';
import 'package:aji_tfarraj/features/notifications/data/notification_repository.dart'
    show sharedPreferencesProvider;
import 'package:aji_tfarraj/features/notifications/domain/app_notification.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';
import 'package:aji_tfarraj/features/upcoming/data/seat_alerts.dart';
import 'package:aji_tfarraj/features/upcoming/domain/upcoming_episode.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/seat_alert_button.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/upcoming_episode_card.dart';
import 'package:aji_tfarraj/features/upcoming/presentation/upcoming_episode_tile.dart';

final _now = DateTime(2026, 12, 5, 12);

Map<String, dynamic> _ep(
  int id, {
  DateTime? at,
  int capacity = 100,
  int reserved = 10,
  bool active = true,
}) =>
    {
      'id': id,
      'title': 'Épisode $id',
      'starts_at': at?.toUtc().toIso8601String(),
      'ends_at': at?.add(const Duration(hours: 3)).toUtc().toIso8601String(),
      'city': 'Casablanca',
      'studio': 'Studio 2M',
      'capacity': capacity,
      'reserved_seats': reserved,
      'is_active': active,
    };

Show _show(
  int id, {
  List<Map<String, dynamic>> episodes = const [],
  Map<String, dynamic>? next,
  bool active = true,
}) =>
    Show.fromJson({
      'id': id,
      'title': 'Émission $id',
      'title_ar': 'برنامج $id',
      'city': 'Casablanca',
      'capacity': 100,
      'reserved_seats': 0,
      'is_active': active,
      'episodes': episodes,
      if (next != null) 'next_episode': next,
    });

class _FakeAuth extends AuthStateNotifier {
  _FakeAuth(this.token);
  final String? token;
  @override
  Future<String?> build() async => token;
}

class _FakeRepo implements SeatAlertsRepository {
  _FakeRepo({this.fail, this.server = const {}});
  final int? fail;
  final Set<int> server;
  final calls = <String>[];

  DioException _error(String path) => DioException(
        requestOptions: RequestOptions(path: path),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: path),
          statusCode: fail,
        ),
      );

  @override
  Future<Set<int>> fetch() async => server;

  @override
  Future<void> subscribe(int episodeId) async {
    calls.add('+$episodeId');
    if (fail != null) throw _error('/api/episodes/$episodeId/seat-alert');
  }

  @override
  Future<void> unsubscribe(int episodeId) async {
    calls.add('-$episodeId');
    if (fail != null) throw _error('/api/episodes/$episodeId/seat-alert');
  }
}

Future<ProviderContainer> _container({
  String? token = 'tok',
  _FakeRepo? repo,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(sp),
    authStateProvider.overrideWith(() => _FakeAuth(token)),
    seatAlertsRepositoryProvider.overrideWithValue(repo ?? _FakeRepo()),
  ]);
  await c.read(authStateProvider.future);
  return c;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await initializeDateFormatting('ar');
  });

  group('l\'agenda', () {
    test('datés, actifs, à venir ; du plus proche au plus lointain', () {
      final rows = buildUpcomingEpisodes([
        _show(1, episodes: [
          _ep(11, at: _now.add(const Duration(days: 3))),
          _ep(12, at: _now.subtract(const Duration(days: 1))), // passé
          _ep(13), // sans date
          _ep(14, at: _now.add(const Duration(days: 1)), active: false),
        ]),
        _show(2, episodes: [_ep(21, at: _now.add(const Duration(hours: 5)))]),
        _show(3,
            active: false,
            episodes: [_ep(31, at: _now.add(const Duration(days: 2)))]),
      ], _now);

      expect(rows.map((r) => r.episode.id), [21, 11]);
      expect(rows.first.show.id, 2);
    });

    test('une émission sans épisodes détaillés compte pour son prochain', () {
      final rows = buildUpcomingEpisodes([
        _show(1, next: _ep(11, at: _now.add(const Duration(days: 1)))),
      ], _now);
      expect(rows.single.episode.id, 11);
    });

    test('un même épisode n\'apparaît qu\'une fois', () {
      final ep = _ep(11, at: _now.add(const Duration(days: 1)));
      final rows = buildUpcomingEpisodes([
        _show(1, episodes: [ep]),
        _show(1, episodes: [ep]), // page en double
      ], _now);
      expect(rows, hasLength(1));
    });

    test('places, dernières places, complet', () {
      UpcomingEpisode row(int reserved) => buildUpcomingEpisodes([
            _show(1, episodes: [
              _ep(1, at: _now.add(const Duration(days: 1)), reserved: reserved)
            ])
          ], _now)
              .single;
      expect(row(10).seatState, SeatState.open);
      expect(row(90).seatState, SeatState.last);
      expect(row(100).seatState, SeatState.full);
      expect(row(120).seatState, SeatState.full);
    });

    test('groupé par jour, dans l\'ordre', () {
      final rows = buildUpcomingEpisodes([
        _show(1, episodes: [
          _ep(1, at: DateTime(2026, 12, 6, 18)),
          _ep(2, at: DateTime(2026, 12, 6, 21)),
          _ep(3, at: DateTime(2026, 12, 9, 20)),
        ]),
      ], _now);
      final groups = groupByDay(rows);
      expect(groups.map((g) => g.day), [
        DateTime(2026, 12, 6),
        DateTime(2026, 12, 9),
      ]);
      expect(groups.first.rows.map((r) => r.episode.id), [1, 2]);
    });

    test('« Aujourd\'hui », « Demain », sinon la date', () {
      const fr = UpcomingCopyFr();
      expect(upcomingDayLabel(DateTime(2026, 12, 5), _now, fr, isAr: false),
          'Aujourd\'hui');
      expect(upcomingDayLabel(DateTime(2026, 12, 6), _now, fr, isAr: false),
          'Demain');
      expect(
          upcomingDayLabel(DateTime(2026, 12, 6), _now, const UpcomingCopyAr(),
              isAr: true),
          'غدا');
    });
  });

  group('la réponse des alertes', () {
    test('toutes les formes se lisent', () {
      expect(
          parseSeatAlertIds({
            'data': [
              {'episode_id': 3},
              {'id': 4},
              5,
              '6',
              'x',
              null,
            ]
          }),
          {3, 4, 5, 6});
      expect(parseSeatAlertIds([7, 8]), {7, 8});
      expect(parseSeatAlertIds(null), isEmpty);
      expect(parseSeatAlertIds({'message': 'ok'}), isEmpty);
    });
  });

  group('la cloche', () {
    test('activer puis retirer : le serveur et le téléphone suivent', () async {
      final repo = _FakeRepo();
      final c = await _container(repo: repo);
      final n = c.read(seatAlertsProvider.notifier);

      expect(await n.toggle(42), isTrue);
      expect(c.read(seatAlertsProvider), {42});
      expect(
          c.read(sharedPreferencesProvider).getStringList(kSeatAlertsPrefsKey),
          ['42']);

      expect(await n.toggle(42), isFalse);
      expect(c.read(seatAlertsProvider), isEmpty);
      expect(repo.calls, ['+42', '-42']);
    });

    test('un serveur sans la route : retour en arrière, « bientôt »', () async {
      final c = await _container(repo: _FakeRepo(fail: 404));
      await expectLater(
        c.read(seatAlertsProvider.notifier).toggle(42),
        throwsA(isA<SeatAlertException>()
            .having((e) => e.reason, 'reason', SeatAlertFailure.unavailable)),
      );
      expect(c.read(seatAlertsProvider), isEmpty);
    });

    test('une erreur serveur : retour en arrière', () async {
      final c = await _container(repo: _FakeRepo(fail: 500));
      await expectLater(
        c.read(seatAlertsProvider.notifier).toggle(42),
        throwsA(isA<SeatAlertException>()
            .having((e) => e.reason, 'reason', SeatAlertFailure.other)),
      );
      expect(c.read(seatAlertsProvider), isEmpty);
    });

    test('personne de connecté : rien n\'est envoyé, il faut se connecter',
        () async {
      final repo = _FakeRepo();
      final c = await _container(token: null, repo: repo);
      await expectLater(
        c.read(seatAlertsProvider.notifier).toggle(42),
        throwsA(isA<SeatAlertException>()
            .having((e) => e.reason, 'reason', SeatAlertFailure.needsLogin)),
      );
      expect(repo.calls, isEmpty);
    });

    test('déconnecté : les alertes du compte précédent sont oubliées',
        () async {
      final c = await _container(token: null, prefs: {
        kSeatAlertsPrefsKey: ['1', '2'],
      });
      expect(c.read(seatAlertsProvider), isEmpty);
      expect(
          c.read(sharedPreferencesProvider).getStringList(kSeatAlertsPrefsKey),
          isNull);
    });

    test('connecté : le serveur fait foi', () async {
      final c = await _container(
        repo: _FakeRepo(server: {9}),
        prefs: {
          kSeatAlertsPrefsKey: ['1'],
        },
      );
      expect(c.read(seatAlertsProvider), {1});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(seatAlertsProvider), {9});
    });
  });

  group('la notification « place libérée »', () {
    AppNotification notif(Map<String, dynamic> data) =>
        AppNotification.fromRemoteMessage(data);

    test('ouvre l\'épisode prêt à réserver', () {
      expect(
        PushRouter.getRouteForNotification(notif({
          'type': 'seat_available',
          'show_id': '3',
          'episode_id': '17',
        })),
        Routes.episodeReserve('3', '17'),
      );
    });

    test('sans épisode : la fiche ; sans rien : l\'agenda', () {
      expect(
          PushRouter.getRouteFromData({'type': 'seat_available', 'show_id': 3}),
          Routes.showDetail('3'));
      expect(PushRouter.getRouteFromData({'type': 'seat_available'}),
          Routes.upcoming);
    });

    test('un deep_link vers l\'agenda ou la fidélité est accepté', () {
      expect(
          PushRouter.getRouteFromData({'deep_link': '/upcoming'}), '/upcoming');
      expect(
          PushRouter.getRouteFromData({'deep_link': '/loyalty'}), '/loyalty');
      expect(PushRouter.getRouteFromData({'deep_link': '/admin'}), '/home');
    });

    test('une campagne peut ouvrir l\'agenda et la fidélité', () {
      expect(campaignScreenRoute('upcoming').route, Routes.upcoming);
      expect(campaignScreenRoute('loyalty').route, Routes.loyalty);
    });
  });

  group('la ligne', () {
    Future<void> pump(
        WidgetTester tester, UpcomingEpisode row, AppLocale locale) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          stringsProvider.overrideWithValue(AppStrings(locale)),
          isRtlProvider.overrideWithValue(locale == AppLocale.ar),
          authStateProvider.overrideWith(() => _FakeAuth(null)),
        ],
        child: MaterialApp(
          home: Directionality(
            textDirection:
                locale == AppLocale.ar ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: UpcomingEpisodeTile(row: row, showDay: true),
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
    }

    UpcomingEpisode row({int reserved = 10}) => UpcomingEpisode(
          _show(1),
          _show(1, episodes: [
            _ep(5,
                at: DateTime.now().add(const Duration(days: 3)),
                reserved: reserved)
          ]).episodes.single,
        );

    for (final locale in AppLocale.values) {
      testWidgets('des places : le nombre, sans débordement (${locale.name})',
          (tester) async {
        await pump(tester, row(), locale);
        final copy = AppStrings(locale).upcoming;
        expect(find.text(copy.seatsLeft(90)), findsOneWidget);
        expect(find.text(copy.alertMe), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('complet : « M\'alerter » (${locale.name})', (tester) async {
        await pump(tester, row(reserved: 100), locale);
        final copy = AppStrings(locale).upcoming;
        expect(find.text(copy.alertMe), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'la cloche tient dans une colonne sans largeur (fiche de l\'émission)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          stringsProvider.overrideWithValue(AppStrings(AppLocale.fr)),
          authStateProvider.overrideWith(() => _FakeAuth(null)),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Expanded(child: Text('Épisode')),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [SeatAlertButton(episodeId: 1)],
                ),
              ],
            ),
          ),
        ),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Pas connecté : un toucher le dit, rien ne s'allume.
      await tester.tap(find.text('M\'alerter'));
      await tester.pump();
      expect(find.text(const UpcomingCopyFr().alertNeedsLogin), findsOneWidget);
      expect(find.text('Alerte activée'), findsNothing);
    });

    testWidgets('dernières places', (tester) async {
      await pump(tester, row(reserved: 96), AppLocale.fr);
      expect(find.text('Plus que 4 places'), findsOneWidget);
    });
  });

  group('l\'affiche (carrousel de l\'accueil)', () {
    final now = DateTime(2026, 12, 5, 12);

    Future<void> pump(WidgetTester tester, Widget child, AppLocale locale) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          stringsProvider.overrideWithValue(AppStrings(locale)),
          isRtlProvider.overrideWithValue(locale == AppLocale.ar),
          authStateProvider.overrideWith(() => _FakeAuth(null)),
        ],
        child: MaterialApp(
          home: Directionality(
            textDirection:
                locale == AppLocale.ar ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(body: Center(child: child)),
          ),
        ),
      ));
      // Le point du « jour même » respire sans fin : pas de pumpAndSettle.
      await tester.pump(const Duration(milliseconds: 600));
    }

    UpcomingEpisode row({
      int reserved = 10,
      Duration from = const Duration(days: 3),
      int id = 5,
    }) =>
        UpcomingEpisode(
          _show(1),
          _show(1, episodes: [
            _ep(id, at: now.add(from), reserved: reserved),
          ]).episodes.single,
        );

    for (final locale in AppLocale.values) {
      testWidgets('des places : le nombre, sans débordement (${locale.name})',
          (tester) async {
        await pump(
            tester, UpcomingEpisodeCard(row: row(), now: now), locale);
        final copy = AppStrings(locale).upcoming;
        expect(find.text(copy.seatsLeft(90)), findsOneWidget);
        expect(find.text(copy.alertMe), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('complet : la cloche, sans débordement (${locale.name})',
          (tester) async {
        await pump(tester, UpcomingEpisodeCard(row: row(reserved: 100), now: now),
            locale);
        final copy = AppStrings(locale).upcoming;
        expect(find.byType(SeatAlertButton), findsOneWidget);
        expect(find.text(copy.full), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('le jour même : « Dans 2 h » (${locale.name})',
          (tester) async {
        await pump(
            tester,
            UpcomingEpisodeCard(
                row: row(from: const Duration(hours: 2)), now: now),
            locale);
        expect(find.text(AppStrings(locale).upcoming.startsIn(120)),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('le carrousel tient à 375 px (${locale.name})',
          (tester) async {
        await pump(
            tester,
            UpcomingCarousel(
              now: now,
              rows: [
                row(id: 1, from: const Duration(hours: 3)),
                row(id: 2, reserved: 97),
                row(id: 3, reserved: 100, from: const Duration(days: 9)),
              ],
            ),
            locale);
        expect(find.byType(UpcomingEpisodeCard), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('dernières places, et plus tard que le jour même', (tester) async {
      await pump(tester, UpcomingEpisodeCard(row: row(reserved: 96), now: now),
          AppLocale.fr);
      expect(find.text('Plus que 4 places'), findsOneWidget);
      expect(find.textContaining('Dans '), findsNothing);
    });

    test('« Dans … » : minutes, puis heures', () {
      const fr = UpcomingCopyFr();
      expect(fr.startsIn(45), 'Dans 45 min');
      expect(fr.startsIn(150), 'Dans 2 h');
    });
  });
}
