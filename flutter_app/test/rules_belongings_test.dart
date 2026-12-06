import 'package:flutter_test/flutter_test.dart';
import 'package:aji_tfarraj/app/localization/app_locale.dart';
import 'package:aji_tfarraj/app/localization/strings.dart';

/// The episode rules (show page, ticket) say the organiser is not responsible
/// for lost or stolen belongings — in both languages, same place in the list.
void main() {
  test('the rules end with the lost-or-stolen belongings disclaimer', () {
    final fr = const AppStrings(AppLocale.fr).rulesItems;
    final ar = const AppStrings(AppLocale.ar).rulesItems;

    expect(fr.length, ar.length);
    expect(fr.last.title, 'Objets personnels');
    expect(fr.last.description, contains('perte ou de vol'));
    expect(ar.last.title, 'المقتنيات الشخصية');
    expect(ar.last.description, allOf(contains('ضياع'), contains('سرقت')));
  });
}
