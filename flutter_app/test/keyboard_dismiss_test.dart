import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aji_tfarraj/app/keyboard_dismiss.dart';

void main() {
  Future<void> pump(WidgetTester tester, VoidCallback onPressed) =>
      tester.pumpWidget(MaterialApp(
        builder: (context, child) => KeyboardDismissOnTap(child: child!),
        home: Scaffold(
          body: Column(
            children: [
              const TextField(
                key: Key('field'),
                keyboardType: TextInputType.number,
              ),
              ElevatedButton(onPressed: onPressed, child: const Text('OK')),
              const Expanded(child: SizedBox.expand(key: Key('empty'))),
            ],
          ),
        ),
      ));

  bool focused(WidgetTester tester) => tester
      .widget<EditableText>(find.byType(EditableText))
      .focusNode
      .hasFocus;

  testWidgets('un appui dans le vide ferme le clavier', (tester) async {
    await pump(tester, () {});
    await tester.tap(find.byKey(const Key('field')));
    await tester.pump();
    expect(focused(tester), isTrue);

    await tester.tap(find.byKey(const Key('empty')));
    await tester.pump();
    expect(focused(tester), isFalse);
  });

  testWidgets('un appui sur le champ le garde ouvert, un bouton répond',
      (tester) async {
    var pressed = 0;
    await pump(tester, () => pressed++);
    await tester.tap(find.byKey(const Key('field')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('field')));
    await tester.pump();
    expect(focused(tester), isTrue);

    await tester.enterText(find.byKey(const Key('field')), '42');
    await tester.tap(find.text('OK'));
    await tester.pump();
    expect(pressed, 1);
    expect(find.text('42'), findsOneWidget);
  });
}
