import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aji_tfarraj/app/analytics/analytics_service.dart';
import 'package:aji_tfarraj/app/copywriting/reserve_block_copy.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/app/network/api_client.dart';
import 'package:aji_tfarraj/features/auth/domain/user.dart';
import 'package:aji_tfarraj/features/reservation/booking_bottom_bar_widget.dart';
import 'package:aji_tfarraj/features/reservations/domain/reservation.dart';
import 'package:aji_tfarraj/features/reservations/domain/reserve_block.dart';
import 'package:aji_tfarraj/features/reservations/presentation/reserve_block_view.dart';
import 'package:aji_tfarraj/features/shows/domain/episode.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';

/// Une réservation qui ne passera pas se dit AVANT l'appui : déjà réservé,
/// même jour, profil incomplet, complet, âge. Et quand le serveur refuse
/// quand même, le refus est nommé, pour l'événement `reserve_error` comme
/// pour l'écran.

final _now = DateTime.utc(2026, 12, 5, 10);
final _start = DateTime.utc(2026, 12, 9, 19); // 20:00 à Casablanca

Episode _episode({
  int id = 11,
  DateTime? startsAt,
  bool noDate = false,
  int capacity = 300,
  int reserved = 120,
  bool isActive = true,
}) =>
    Episode(
      id: id,
      title: 'Prime $id',
      startsAt: noDate ? null : (startsAt ?? _start),
      city: 'Casablanca',
      capacity: capacity,
      reservedSeats: reserved,
      isActive: isActive,
    );

User _user({
  DateTime? birthday,
  bool complete = true,
  List<String> missing = const [],
}) =>
    User(
      id: 1,
      name: 'Salma',
      email: 'salma@example.com',
      profileComplete: complete,
      missingProfileFields: missing,
      dateOfBirth: birthday ?? DateTime(1995, 3, 14),
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

Reservation _reservation({
  int id = 90,
  int showId = 7,
  int? episodeId = 11,
  String status = 'pending_review',
  String showTitle = 'Starlight',
  DateTime? startsAt,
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
        title: showTitle,
        isActive: true,
        city: 'Casablanca',
        capacity: 300,
        reservedSeats: 0,
        startsAt: startsAt ?? _start,
      ),
    );

ReserveBlock? _block({
  Episode? episode,
  User? user,
  List<Reservation>? reservations = const [],
  int showId = 7,
}) =>
    reserveBlockFor(
      showId: showId,
      episode: episode ?? _episode(),
      user: user ?? _user(),
      reservations: reservations,
      now: _now,
    );

ApiException _refusal(int status, Map<String, dynamic> body) =>
    ApiException.fromDioError(DioException(
      requestOptions: RequestOptions(path: '/reservations'),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/reservations'),
        statusCode: status,
        data: body,
      ),
    ));

class _RecordingAnalytics extends AnalyticsService {
  _RecordingAnalytics() : super(null);

  final logged = <Map<String, Object?>>[];

  @override
  Future<void> logReserveError({
    required String reason,
    required String stage,
    required int showId,
    int? episodeId,
    int? statusCode,
    String? errorCode,
    List<String> missingFields = const [],
  }) async {
    logged.add({
      'reason': reason,
      'stage': stage,
      'show_id': showId,
      'episode_id': episodeId,
      'missing_fields': missingFields,
    });
  }
}

void main() {
  group('reserveBlockFor — ce qui se voit avant l\'appui', () {
    test('rien ne bloque : null', () {
      expect(_block(), isNull);
    });

    test('déjà une demande pour cet épisode : déjà réservé, avec elle', () {
      final mine = _reservation(status: 'contacting');
      final block = _block(reservations: [mine]);
      expect(block?.reason, ReserveBlockReason.alreadyReserved);
      expect(block?.reservation, same(mine));
    });

    test('une demande approuvée ou passée compte aussi', () {
      for (final status in ['approved', 'checked_in', 'expired']) {
        expect(_block(reservations: [_reservation(status: status)])?.reason,
            ReserveBlockReason.alreadyReserved,
            reason: status);
      }
    });

    test('une demande annulée ne bloque pas : on peut redemander', () {
      expect(_block(reservations: [_reservation(status: 'cancelled')]), isNull);
    });

    test('une demande refusée par l\'équipe : refusé', () {
      expect(_block(reservations: [_reservation(status: 'rejected')])?.reason,
          ReserveBlockReason.rejected);
    });

    test('déjà réservé passe avant complet', () {
      final full = _episode(reserved: 300);
      expect(_block(episode: full, reservations: [_reservation()])?.reason,
          ReserveBlockReason.alreadyReserved);
      expect(_block(episode: full)?.reason, ReserveBlockReason.soldOut);
    });

    test('épisode désactivé ou déjà commencé : fermé', () {
      expect(_block(episode: _episode(isActive: false))?.reason,
          ReserveBlockReason.unavailable);
      expect(_block(episode: _episode(startsAt: _now))?.reason,
          ReserveBlockReason.unavailable);
    });

    test('moins de 18 ans : âge, même avec un profil incomplet', () {
      final minor = _user(
        birthday: DateTime(2008, 12, 6), // 18 ans demain
        complete: false,
        missing: ['phone_number'],
      );
      expect(_block(user: minor)?.reason, ReserveBlockReason.age);
    });

    test('18 ans aujourd\'hui : ça passe', () {
      expect(_block(user: _user(birthday: DateTime(2008, 12, 5))), isNull);
    });

    test('« Bientôt » n\'est pas une erreur : pas d\'âge ni de profil', () {
      final minor = _user(birthday: DateTime(2012, 1, 1));
      expect(_block(episode: _episode(noDate: true), user: minor), isNull);
      // Mais une demande déjà faite reste visible.
      expect(
        _block(episode: _episode(noDate: true), reservations: [_reservation()])
            ?.reason,
        ReserveBlockReason.alreadyReserved,
      );
    });

    group('même jour', () {
      Reservation other(String status, {DateTime? at, int showId = 8}) =>
          _reservation(
            id: 55,
            showId: showId,
            episodeId: 40,
            status: status,
            showTitle: 'Rachid Show',
            startsAt: at ?? DateTime.utc(2026, 12, 9, 13),
          );

      test('confirmé sur une autre émission ce jour-là : même jour', () {
        final conflict = other('approved');
        final block = _block(reservations: [conflict]);
        expect(block?.reason, ReserveBlockReason.sameDay);
        expect(block?.reservation, same(conflict));
        expect(_block(reservations: [other('checked_in')])?.reason,
            ReserveBlockReason.sameDay);
      });

      test('une simple demande en attente ne bloque pas : le staff choisira',
          () {
        expect(_block(reservations: [other('pending_review')]), isNull);
        expect(_block(reservations: [other('contacting')]), isNull);
      });

      test('un autre épisode de la même émission ne bloque pas', () {
        expect(_block(reservations: [other('approved', showId: 7)]), isNull);
      });

      test('un autre jour ne bloque pas', () {
        expect(
          _block(reservations: [
            other('approved', at: DateTime.utc(2026, 12, 10, 19)),
          ]),
          isNull,
        );
      });

      test('« jour » au sens du serveur : la date UTC', () {
        // 00:30 le 10 à Casablanca, mais le 9 en UTC : même jour serveur.
        final late = _episode(startsAt: DateTime.utc(2026, 12, 9, 23, 30));
        expect(_block(episode: late, reservations: [other('approved')])?.reason,
            ReserveBlockReason.sameDay);
      });
    });

    group('profil', () {
      test('des champs manquent : profil incomplet, avec la liste', () {
        final block = _block(
          user: _user(complete: false, missing: ['birthday', 'phone_number']),
        );
        expect(block?.reason, ReserveBlockReason.profileIncomplete);
        expect(block?.missingFields, ['birthday', 'phone_number']);
      });

      test('seule la photo manque côté serveur : on laisse passer', () {
        expect(_block(user: _user(complete: false, missing: ['avatar_url'])),
            isNull);
      });

      test('même jour passe avant profil : inutile de compléter pour rien', () {
        final block = _block(
          user: _user(complete: false, missing: ['gender']),
          reservations: [
            _reservation(id: 55, showId: 8, episodeId: 40, status: 'approved'),
          ],
        );
        expect(block?.reason, ReserveBlockReason.sameDay);
      });
    });

    test('réservations pas encore chargées : on ne bloque que sur le profil',
        () {
      expect(_block(reservations: null), isNull);
      expect(
        _block(
          reservations: null,
          user: _user(complete: false, missing: ['district']),
        )?.reason,
        ReserveBlockReason.profileIncomplete,
      );
    });
  });

  group('ageOn', () {
    test('années révolues, comme le serveur', () {
      expect(ageOn(DateTime(2000, 6, 15), DateTime(2018, 6, 14)), 17);
      expect(ageOn(DateTime(2000, 6, 15), DateTime(2018, 6, 15)), 18);
      expect(ageOn(DateTime(2000, 6, 15), DateTime(2018, 12, 1)), 18);
    });
  });

  group('classifyReserveError — le refus du serveur, nommé', () {
    test('pas de réseau', () {
      final e = ApiException.fromDioError(DioException(
        requestOptions: RequestOptions(path: '/reservations'),
        type: DioExceptionType.connectionError,
      ));
      expect(classifyReserveError(e).reason, ReserveBlockReason.network);
    });

    test('409 PROFILE_INCOMPLETE, avec les champs (photo en retard exclue)',
        () {
      final block = classifyReserveError(_refusal(409, {
        'message': 'Veuillez compléter votre profil avant de réserver.',
        'code': 'PROFILE_INCOMPLETE',
        'missing_fields': ['avatar_url', 'live_photo_captured_at', 'gender'],
      }));
      expect(block.reason, ReserveBlockReason.profileIncomplete);
      expect(block.missingFields, ['live_photo_captured_at', 'gender']);
    });

    test('RESERVATION_REJECTED', () {
      expect(
        classifyReserveError(_refusal(422, {
          'message': 'Votre réservation pour cet épisode a été refusée.',
          'code': 'RESERVATION_REJECTED',
        })).reason,
        ReserveBlockReason.rejected,
      );
    });

    test('épisode fermé, sous tous ses codes', () {
      for (final code in [
        'EPISODE_UNAVAILABLE',
        'EPISODE_NOT_SCHEDULED',
        'SHOW_INACTIVE',
        'NO_UPCOMING_EPISODE',
      ]) {
        expect(
          classifyReserveError(_refusal(422, {'message': '…', 'code': code}))
              .reason,
          ReserveBlockReason.unavailable,
          reason: code,
        );
      }
    });

    test('déjà réservé : reconnu à reserved_seats, pas au texte', () {
      expect(
        classifyReserveError(_refusal(422, {
          'message': 'Vous avez déjà réservé une place pour cet épisode.',
          'reserved_seats': 1,
        })).reason,
        ReserveBlockReason.alreadyReserved,
      );
    });

    test('complet : reconnu à available_seats, message en anglais compris', () {
      expect(
        classifyReserveError(_refusal(422, {
          'message': 'Not enough seats available',
          'available_seats': 0,
        })).reason,
        ReserveBlockReason.soldOut,
      );
    });

    test('le reste : inconnu', () {
      expect(
          classifyReserveError(_refusal(500, {'message': 'Server Error'}))
              .reason,
          ReserveBlockReason.unknown);
      expect(
        classifyReserveError(_refusal(422, {
          'message': 'The referral code field must not be greater than 10.',
          'errors': {
            'referral_code': ['…']
          },
        })).reason,
        ReserveBlockReason.unknown,
      );
    });

    test('ApiException garde le corps de la réponse', () {
      final e = _refusal(422, {'message': 'x', 'reserved_seats': 1});
      expect(e.body?['reserved_seats'], 1);
    });
  });

  group('analytics', () {
    test('les noms de raison sont stables', () {
      expect(ReserveBlockReason.values.map((r) => r.analyticsName), [
        'already_reserved',
        'rejected',
        'unavailable',
        'sold_out',
        'age',
        'same_day',
        'profile_incomplete',
        'network',
        'unknown',
      ]);
    });
  });

  group('textes', () {
    for (final locale in AppLocale.values) {
      test('chaque blocage a un titre, une phrase et un bouton ($locale)', () {
        final s = AppStrings(locale);
        final blocks = [
          ReserveBlock(ReserveBlockReason.alreadyReserved,
              reservation: _reservation()),
          const ReserveBlock(ReserveBlockReason.alreadyReserved),
          const ReserveBlock(ReserveBlockReason.rejected),
          const ReserveBlock(ReserveBlockReason.unavailable),
          const ReserveBlock(ReserveBlockReason.soldOut),
          const ReserveBlock(ReserveBlockReason.age),
          ReserveBlock(ReserveBlockReason.sameDay,
              reservation: _reservation(showTitle: 'Rachid Show')),
          const ReserveBlock(ReserveBlockReason.profileIncomplete,
              missingFields: ['birthday']),
        ];
        for (final block in blocks) {
          final t = ReserveBlockTexts.of(
            block,
            s.reserveBlock,
            isAr: locale == AppLocale.ar,
            soldOutCta: s.reserveSeatsSoldOutCta,
          );
          expect(t.title, isNotEmpty, reason: '${block.reason}');
          expect(t.body, isNotEmpty, reason: '${block.reason}');
          expect(t.cta, isNotEmpty, reason: '${block.reason}');
        }
      });
    }

    test('même jour nomme l\'autre émission', () {
      const c = ReserveBlockCopyFr();
      expect(c.sameDayBody('Rachid Show'), contains('« Rachid Show »'));
    });

    test('les champs manquants : un libellé par chose à remplir', () {
      const c = ReserveBlockCopyFr();
      expect(
        missingProfileLabels(c, [
          'first_name',
          'last_name',
          'phone_country_code',
          'phone_number',
          'live_photo_captured_at',
          'something_new',
        ]),
        [c.fieldName, c.fieldPhone, c.fieldPhoto],
      );
      expect(c.profileBody(missingProfileLabels(c, ['birthday'])),
          'Il manque : votre date de naissance.');
    });
  });

  group('écran', () {
    const s = AppStrings(AppLocale.fr);

    Future<void> pumpBar(
      WidgetTester tester, {
      String? blockedLabel,
      VoidCallback? onUnblock,
    }) =>
        tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: BookingBottomBar(
                isLoading: false,
                isSoldOut: false,
                canConfirm: false,
                onConfirm: () {},
                s: s,
                blockedLabel: blockedLabel,
                onUnblock: onUnblock,
              ),
            ),
          ),
        ));

    testWidgets('bloqué avec une sortie : le bouton y mène', (tester) async {
      var tapped = 0;
      await pumpBar(tester,
          blockedLabel: 'Compléter mon profil', onUnblock: () => tapped++);
      expect(find.text('Confirmer la réservation'), findsNothing);
      await tester.tap(find.text('Compléter mon profil'));
      expect(tapped, 1);
    });

    testWidgets('bloqué sans sortie : le bouton reste grisé', (tester) async {
      await pumpBar(tester, blockedLabel: 'Réservé aux 18 ans et plus');
      final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('le blocage est expliqué, sans bouton en double',
        (tester) async {
      const block = ReserveBlock(ReserveBlockReason.profileIncomplete,
          missingFields: ['birthday', 'gender']);
      final texts = ReserveBlockTexts.of(block, s.reserveBlock,
          isAr: false, soldOutCta: s.reserveSeatsSoldOutCta);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ReserveBlockNotice(block: block, texts: texts),
        ),
      ));
      expect(find.text('Complétez votre profil pour réserver'), findsOneWidget);
      expect(find.text('Il manque : votre date de naissance, votre genre.'),
          findsOneWidget);
      expect(find.byType(ButtonStyleButton), findsNothing);
    });
  });

  group('reserve_error « precheck »', () {
    Future<_RecordingAnalytics> pumpLogged(
      WidgetTester tester,
      ReserveBlockLog log,
      ReserveBlock block,
    ) async {
      final analytics = _RecordingAnalytics();
      await tester.pumpWidget(ProviderScope(
        overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
        child: MaterialApp(
          home: Consumer(builder: (context, ref, _) {
            log.shown(context, ref, block, showId: 7, episodeId: 11);
            return const SizedBox();
          }),
        ),
      ));
      await tester.pump();
      return analytics;
    }

    testWidgets('une fois par écran et par raison, après l\'affichage',
        (tester) async {
      final log = ReserveBlockLog();
      const block = ReserveBlock(ReserveBlockReason.profileIncomplete,
          missingFields: ['birthday']);
      final analytics = await pumpLogged(tester, log, block);
      expect(analytics.logged, [
        {
          'reason': 'profile_incomplete',
          'stage': 'precheck',
          'show_id': 7,
          'episode_id': 11,
          'missing_fields': ['birthday'],
        },
      ]);

      // Reconstruit : pas de doublon.
      await tester.pumpWidget(const SizedBox());
      final again = await pumpLogged(tester, log, block);
      expect(again.logged, isEmpty);
    });

    testWidgets('pas pour un écran resté en dessous', (tester) async {
      final analytics = _RecordingAnalytics();
      final log = ReserveBlockLog();
      final navigator = GlobalKey<NavigatorState>();
      final block =
          ValueNotifier(const ReserveBlock(ReserveBlockReason.sameDay));
      addTearDown(block.dispose);

      await tester.pumpWidget(ProviderScope(
        overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
        child: MaterialApp(
          navigatorKey: navigator,
          home: ValueListenableBuilder<ReserveBlock>(
            valueListenable: block,
            builder: (context, value, _) => Consumer(
              builder: (context, ref, _) {
                log.shown(context, ref, value, showId: 7, episodeId: 11);
                return const SizedBox();
              },
            ),
          ),
        ),
      ));
      await tester.pump();
      expect(analytics.logged.map((e) => e['reason']), ['same_day']);

      // Un écran par-dessus ; celui d'en dessous se reconstruit (la nouvelle
      // réservation arrive) : rien à journaliser, personne ne l'a vu.
      navigator.currentState!
          .push(MaterialPageRoute<void>(builder: (_) => const SizedBox()));
      await tester.pumpAndSettle();
      block.value = const ReserveBlock(ReserveBlockReason.alreadyReserved);
      await tester.pump();
      await tester.pump();
      expect(analytics.logged.map((e) => e['reason']), ['same_day']);

      // Revenu dessus, il s'affiche : là, il compte.
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      block.value = const ReserveBlock(ReserveBlockReason.alreadyReserved,
          missingFields: []);
      await tester.pump();
      await tester.pump();
      expect(analytics.logged.map((e) => e['reason']),
          ['same_day', 'already_reserved']);
    });
  });
}
