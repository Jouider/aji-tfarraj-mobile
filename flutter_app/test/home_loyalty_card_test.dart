// « Ma fidélité » sur l'accueil : les points et le niveau, visibles à chaque
// ouverture.
//
// Ce qui doit tenir : les points se lisent, le niveau et ce qu'il reste
// aussi ; au dernier niveau, plus de barre ; sans niveau, une phrase qui dit
// comment gagner des points ; rien ne déborde à 375 px, en arabe non plus.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:aji_tfarraj/app/copywriting/loyalty_home_copy.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/locale_provider.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';
import 'package:aji_tfarraj/features/badges/domain/badge.dart';
import 'package:aji_tfarraj/features/loyalty/presentation/widgets/home_loyalty_card.dart';

const _bronze = LevelBadge(
  key: 'bronze',
  level: 2,
  labelFr: 'Bronze',
  labelAr: 'برونز',
  colorHex: '#CD7F32',
  emoji: '🥉',
  count: 3,
  nextLevelAt: 6,
);

const _diamond = LevelBadge(
  key: 'diamant',
  level: 6,
  labelFr: 'Diamant',
  labelAr: 'ألماس',
  emoji: '💎',
  count: 90,
);

Future<void> _pump(
  WidgetTester tester, {
  int? balance,
  LevelBadge? badge,
  AppLocale locale = AppLocale.fr,
}) async {
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      stringsProvider.overrideWithValue(AppStrings(locale)),
      isRtlProvider.overrideWithValue(locale == AppLocale.ar),
    ],
    child: MaterialApp(
      home: Directionality(
        textDirection:
            locale == AppLocale.ar ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: HomeLoyaltyCardView(balance: balance, badge: badge),
        ),
      ),
    ),
  ));
  // Les points comptent jusqu'à leur valeur : on attend la fin.
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('ar');
  });

  testWidgets('les points, le niveau et ce qu\'il reste', (tester) async {
    await _pump(tester, balance: 1250, badge: _bronze);
    expect(find.text('Ma fidélité'), findsOneWidget);
    expect(find.textContaining('250 points'), findsOneWidget);
    expect(find.text('Bronze'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text(AppStrings(AppLocale.fr).badgeRemainingAttendance(3)),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('au dernier niveau, plus de barre', (tester) async {
    await _pump(tester, balance: 40, badge: _diamond);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text(AppStrings(AppLocale.fr).badgeMaxReached), findsOneWidget);
  });

  testWidgets('sans niveau : comment gagner des points', (tester) async {
    await _pump(tester, balance: 1);
    expect(find.text('1 point'), findsOneWidget);
    expect(find.text(const LoyaltyHomeCopyFr().earnHint), findsOneWidget);
  });

  testWidgets('en arabe, à 375 px', (tester) async {
    await _pump(tester, balance: 123456, badge: _bronze, locale: AppLocale.ar);
    expect(find.text('الوفاء ديالي'), findsOneWidget);
    expect(find.text('برونز'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
