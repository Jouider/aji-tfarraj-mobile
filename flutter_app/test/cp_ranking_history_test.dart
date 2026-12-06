// The charge public's ranking and the history of their money (05/12/2026).
//
// The ranking must never show anyone's money, only how many people came.
// The history must explain, on a tap, why money was taken back, and page
// through everything with filters. Pumped at phone width, in French and in
// Arabic, to catch a layout exception as much as a wrong label.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aji_tfarraj/app/copywriting/cp_space_copy.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/features/charge_public/data/charge_public_repository.dart';
import 'package:aji_tfarraj/features/charge_public/domain/cp_history.dart';
import 'package:aji_tfarraj/features/charge_public/domain/cp_ranking.dart';
import 'package:aji_tfarraj/features/charge_public/presentation/cp_history_screen.dart';
import 'package:aji_tfarraj/features/charge_public/presentation/cp_ranking_tab.dart';

Map<String, dynamic> _ranking({Map<String, dynamic>? me, String? prize}) => {
      'period': 'month',
      'show_id': null,
      'total': 4,
      'me': me ??
          {
            'rank': 2,
            'came': 3,
            'new': 1,
            'gap_to_next': 3,
            'next_name': 'Youssef A.',
            'gap_to_enter': null,
            'gap_to_first': 3,
          },
      'top': [
        {'rank': 1, 'name': 'Youssef A.', 'avatar_url': null, 'came': 5, 'is_me': false},
        {'rank': 2, 'name': 'Hind B.', 'avatar_url': null, 'came': 3, 'is_me': true},
        {'rank': 2, 'name': 'Sara C.', 'avatar_url': null, 'came': 3, 'is_me': false},
        {'rank': 4, 'name': 'Omar D.', 'avatar_url': null, 'came': 1, 'is_me': false},
      ],
      'prize': prize,
      'shows': [
        {'id': 1, 'title': 'Saat Saraha'},
        {'id': 2, 'title': 'Rachid Show'},
      ],
    };

Map<String, dynamic> _line(String id, String kind, String group, int amount,
        {String? guest,
        String? counterpart,
        String? reason,
        bool moved = false,
        int? was,
        String at = '2026-12-03T21:00:00Z'}) =>
    {
      'id': id,
      'kind': kind,
      'group': group,
      'amount': amount,
      'at': at,
      'guest': guest == null ? null : {'name': guest, 'avatar_url': null},
      'show': 'Saat Saraha',
      'episode_date': '2026-12-03',
      'counterpart': counterpart,
      'reason': reason,
      'label': null,
      'was': was,
      'visit': null,
      'people': null,
      'moved': moved,
    };

final _taken = _line('taken-1', 'taken', 'correction', -20,
    guest: 'Salma Idrissi', counterpart: 'Youssef Aderghal', reason: 'first_cp');

Map<String, dynamic> _page(List<Map<String, dynamic>> lines,
        {int page = 1, int lastPage = 1, int total = 0}) =>
    {
      'data': lines,
      'meta': {
        'page': page,
        'per_page': 20,
        'total': total == 0 ? lines.length : total,
        'last_page': lastPage,
      },
      'summary': {'in': 120, 'out': 20, 'net': 100, 'count': 7, 'corrections': 1},
    };

/// Answers the history from a list of pages and records each call.
class _FakeRepo implements ChargePublicRepository {
  _FakeRepo(this.pages);

  final List<Map<String, dynamic>> pages;
  final calls = <({CpHistoryGroup group, CpHistoryPeriod period, String? q, int page})>[];

  @override
  Future<CpHistoryPage> fetchHistory({
    CpHistoryGroup group = CpHistoryGroup.all,
    CpHistoryPeriod period = CpHistoryPeriod.all,
    String? query,
    int page = 1,
    int perPage = 20,
  }) async {
    calls.add((group: group, period: period, q: query, page: page));
    return CpHistoryPage.fromJson(pages[(page - 1).clamp(0, pages.length - 1)]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pumpWith(
  WidgetTester tester,
  Widget child, {
  AppLocale locale = AppLocale.fr,
  List<Override> overrides = const [],
  Size size = const Size(360, 800),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      stringsProvider.overrideWithValue(AppStrings(locale)),
      ...overrides,
    ],
    child: MaterialApp(
      home: Directionality(
        textDirection:
            locale == AppLocale.ar ? TextDirection.rtl : TextDirection.ltr,
        child: child,
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  group('parsing', () {
    test('the ranking reads ranks, names and people only', () {
      final r = CpRanking.fromJson(_ranking(prize: '  Le 1er gagne 300 DH '));
      expect(r.total, 4);
      expect(r.top.map((e) => (e.rank, e.name, e.came)).toList(), [
        (1, 'Youssef A.', 5),
        (2, 'Hind B.', 3),
        (2, 'Sara C.', 3),
        (4, 'Omar D.', 1),
      ]);
      expect(r.top[1].isMe, isTrue);
      expect(r.me.gapToNext, 3);
      expect(r.prize, 'Le 1er gagne 300 DH');
      expect(r.shows.map((s) => s.title), ['Saat Saraha', 'Rachid Show']);
    });

    test('a blank prize means no banner; a missing me means not ranked', () {
      final r = CpRanking.fromJson({..._ranking(prize: '  '), 'me': null});
      expect(r.prize, isNull);
      expect(r.me.rank, isNull);
    });

    test('the history reads its pages, summary and take-backs', () {
      final p = CpHistoryPage.fromJson(_page([
        _taken,
        _line('taken-gain-1', 'guest', 'gain', 20, guest: 'Salma Idrissi', moved: true),
      ], page: 1, lastPage: 3, total: 45));
      expect(p.entries, hasLength(2));
      expect(p.hasMore, isTrue);
      expect(p.total, 45);
      expect(p.summary.corrections, 1);
      expect(p.entries[0].isTakeBack, isTrue);
      expect(p.entries[0].isCorrection, isTrue);
      expect(p.entries[0].amount, -20);
      expect(p.entries[0].counterpart, 'Youssef Aderghal');
      expect(p.entries[1].moved, isTrue);
      expect(p.entries[1].episodeDate, DateTime(2026, 12, 3));
    });
  });

  group('the ranking tab', () {
    for (final locale in AppLocale.values) {
      testWidgets('podium, my place and no money (${locale.name})',
          (tester) async {
        final c = AppStrings(locale).cpRanking;
        await _pumpWith(
          tester,
          const Scaffold(body: CpRankingTab()),
          locale: locale,
          overrides: [
            cpRankingProvider.overrideWith(
                (ref, q) async => CpRanking.fromJson(_ranking(prize: 'Le 1er gagne 300 DH'))),
          ],
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Youssef A.'), findsWidgets);
        expect(find.text(c.ordinal(2)), findsOneWidget);
        expect(find.text(c.gapToNext(3, 'Youssef A.')), findsOneWidget);
        expect(find.text('Le 1er gagne 300 DH'), findsOneWidget);
        // Jamais de dirhams dans le classement.
        expect(find.textContaining('DH'), findsNWidgets(1)); // le prix seul
        expect(find.textContaining('درهم'), findsNothing);
      });
    }

    testWidgets('not ranked yet: what it takes to enter', (tester) async {
      final c = const AppStrings(AppLocale.fr).cpRanking;
      await _pumpWith(
        tester,
        const Scaffold(body: CpRankingTab()),
        overrides: [
          cpRankingProvider.overrideWith((ref, q) async => CpRanking.fromJson({
                ..._ranking(me: {'rank': null, 'came': 0, 'gap_to_enter': 1}),
              })),
        ],
      );
      expect(find.text(c.notRanked(1)), findsOneWidget);
    });

    testWidgets('the period and the show change the query', (tester) async {
      final seen = <(CpRankingPeriod, int?)>[];
      await _pumpWith(
        tester,
        const Scaffold(body: CpRankingTab()),
        overrides: [
          cpRankingProvider.overrideWith((ref, q) async {
            seen.add(q);
            return CpRanking.fromJson(_ranking());
          }),
        ],
      );
      final c = const AppStrings(AppLocale.fr).cpRanking;

      await tester.tap(find.text(c.period('7')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(c.allShows));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rachid Show'));
      await tester.pumpAndSettle();

      expect(seen, [
        (CpRankingPeriod.month, null),
        (CpRankingPeriod.days7, null),
        (CpRankingPeriod.days7, 2),
      ]);
    });

    testWidgets('nobody ranked: the empty state and the share button',
        (tester) async {
      var shared = false;
      final c = const AppStrings(AppLocale.fr).cpRanking;
      await _pumpWith(
        tester,
        Scaffold(body: CpRankingTab(onShare: () => shared = true)),
        overrides: [
          cpRankingProvider.overrideWith((ref, q) async => CpRanking.fromJson({
                ..._ranking(me: {'rank': null, 'came': 0, 'gap_to_enter': 1}),
                'top': [],
                'total': 0,
              })),
        ],
      );
      expect(find.text(c.empty), findsOneWidget);
      await tester.tap(find.text(c.shareCta));
      expect(shared, isTrue);
    });
  });

  group('the history', () {
    testWidgets('pages through everything and filters on the server',
        (tester) async {
      final first = List.generate(
          20,
          (i) => _line('guest-$i', 'guest', 'gain', 20,
              guest: 'Invité $i',
              at: DateTime.utc(2026, 12, 3, 21).subtract(Duration(hours: i)).toIso8601String()));
      final repo = _FakeRepo([
        _page(first, page: 1, lastPage: 2, total: 21),
        _page([_taken], page: 2, lastPage: 2, total: 21),
      ]);
      final h = const AppStrings(AppLocale.fr).cpHistory;

      await _pumpWith(
        tester,
        const CpHistoryScreen(),
        overrides: [chargePublicRepositoryProvider.overrideWithValue(repo)],
      );
      expect(find.text(h.lineTitle('guest', person: 'Invité 0')), findsOneWidget);
      expect(repo.calls.single.page, 1);

      // Au bout de la liste, la page suivante arrive toute seule.
      await tester.dragUntilVisible(find.text(h.end),
          find.byType(Scrollable).last, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(repo.calls.map((c) => c.page), [1, 2]);
      expect(find.text(h.lineTitle('taken', person: 'Salma Idrissi', other: 'Youssef Aderghal')),
          findsOneWidget);

      // Un filtre repart de la première page, côté serveur.
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.tap(find.text(h.group('correction')));
      await tester.pumpAndSettle();
      expect(repo.calls.last.group, CpHistoryGroup.correction);
      expect(repo.calls.last.page, 1);

      await tester.tap(find.text(h.period('30')));
      await tester.pumpAndSettle();
      expect(repo.calls.last.period, CpHistoryPeriod.days30);
    });

    testWidgets('the search waits for the typing to stop', (tester) async {
      final repo = _FakeRepo([_page([_taken])]);
      await _pumpWith(
        tester,
        const CpHistoryScreen(),
        overrides: [chargePublicRepositoryProvider.overrideWithValue(repo)],
      );
      await tester.enterText(find.byType(TextField), 'Sal');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'Salma');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(repo.calls.map((c) => c.q), ['', 'Salma']);
    });

    for (final locale in AppLocale.values) {
      testWidgets('a take-back explains why, with the other CP (${locale.name})',
          (tester) async {
        final strings = AppStrings(locale);
        final h = strings.cpHistory;
        final entry = CpHistoryEntry.fromJson(_taken);

        await _pumpWith(
          tester,
          Scaffold(body: CpHistoryEntrySheet(entry: entry)),
          locale: locale,
        );

        expect(tester.takeException(), isNull);
        expect(find.text(h.whyTitle), findsOneWidget);
        expect(
            find.text(h.explain('taken',
                person: 'Salma Idrissi',
                other: 'Youssef Aderghal',
                show: 'Saat Saraha',
                date: h.day(DateTime(2026, 12, 3)),
                reason: 'first_cp')),
            findsOneWidget);
        expect(find.text('Youssef Aderghal'), findsOneWidget);
        expect(find.text(h.askSupport), findsOneWidget);
        expect(find.text('−${strings.cp.money(20)}'), findsOneWidget);
      });
    }

    testWidgets('a gain needs no support button', (tester) async {
      final h = const AppStrings(AppLocale.fr).cpHistory;
      await _pumpWith(
        tester,
        Scaffold(
            body: CpHistoryEntrySheet(
                entry: CpHistoryEntry.fromJson(
                    _line('g', 'guest', 'gain', 20, guest: 'Salma Idrissi')))),
      );
      expect(find.text(h.askSupport), findsNothing);
      expect(find.text('+20 DH'), findsOneWidget);
    });

    test('every kind has a title and an explanation, in both languages', () {
      const kinds = [
        'guest', 'returned', 'swap_in', 'walk_in', 'own_visit', 'staff_pay',
        'transfer_in', 'credit', 'payment', 'taken', 'duplicate', 'swap_out',
        'left', 'transfer_out', 'debit', //
      ];
      for (final CpHistoryCopy h in [const CpHistoryCopyFr(), const CpHistoryCopyAr()]) {
        for (final k in kinds) {
          expect(h.lineTitle(k, person: 'Salma', other: 'Youssef'), isNotEmpty, reason: k);
          expect(h.explain(k, person: 'Salma', other: 'Youssef'), isNotEmpty, reason: k);
        }
      }
    });
  });
}
