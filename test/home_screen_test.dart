import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/ui/battle_hero.dart';
import 'package:word_game/ui/home_art.dart';

import 'shared/ui_driver.dart';
import 'widget_test.dart' show loadFonts, start;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('the home picture ships with the app and stays small', () async {
    final data = await rootBundle.load(homeBackdropAsset);
    expect(data.lengthInBytes, inInclusiveRange(1000, 600 * 1024));
  });

  testWidgets('home shows the key art, the hero and a play button', (
    tester,
  ) async {
    await start(tester);
    expect(find.byType(HomeBackdrop), findsOneWidget);
    expect(find.byType(GameLogo), findsOneWidget);
    expect(find.byType(LivingFigure), findsOneWidget);
    expect(find.text('ҮГИЙН'), findsOneWidget);
    expect(find.text('ТОГЛОХ'), findsOneWidget);
    for (final letter in ['Х', 'Ү', 'Ч']) {
      expect(find.text(letter), findsOneWidget);
    }

    // The letters and the button swell, rest and let the screen settle.
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('each line of the title fits on one line', (tester) async {
    await start(tester);
    for (final (word, size) in [('ҮГИЙН', 82.0), ('ДОМОГ', 74.0)]) {
      expect(tester.getSize(find.text(word)).height, closeTo(size, 1));
    }
  });

  testWidgets('the new buttons are read out to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await start(tester);
    for (final label in ['Тоглох', 'Дэлгүүр', 'Дүрэм', 'Тохиргоо', 'Бүртгэл']) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    await tester.tapAndSettle(const Key('settings'));
    expect(find.byKey(const Key('back')), findsOneWidget);
    handle.dispose();
  });
}
