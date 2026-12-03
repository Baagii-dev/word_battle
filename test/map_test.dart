import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/progress.dart';
import 'package:word_game/ui/battle_hero.dart';

import 'shared/ui_driver.dart';
import 'widget_test.dart' show loadFonts, start;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  /// Whether the place of stage [id] is on the screen.
  bool visible(WidgetTester tester, int id) {
    final centre = tester.getCenter(find.byKey(Key('stage-$id')));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    return centre.dy > 0 && centre.dy < screen.height;
  }

  double height(WidgetTester tester, int id) =>
      tester.getCenter(find.byKey(Key('stage-$id'))).dy;

  testWidgets('the road starts at the bottom and marks each place', (
    tester,
  ) async {
    await start(tester, progress: Progress(cleared: {1}));
    await tester.tapAndSettle(const Key('play'));

    for (var id = 1; id < 5; id++) {
      expect(height(tester, id), greaterThan(height(tester, id + 1)));
    }
    // One finished, the hero at the next, three shut.
    Finder inPlace(int id, Finder what) =>
        find.descendant(of: find.byKey(Key('stage-$id')), matching: what);
    expect(inPlace(1, find.byIcon(Icons.check_rounded)), findsOneWidget);
    expect(inPlace(2, find.byType(HeroFace)), findsOneWidget);
    for (final id in [3, 4, 5]) {
      expect(inPlace(id, find.byIcon(Icons.lock)), findsOneWidget);
    }
    expect(find.text('Тоглох'), findsOneWidget);
    expect(find.text('Түгжээтэй'), findsNWidgets(3));
  });

  testWidgets('a long book opens at the stage to play next', (tester) async {
    await start(
      tester,
      progress: Progress(cleared: {for (var id = 101; id <= 108; id++) id}),
    );
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('book-chronicle'));
    expect(chronicle.length, 12);
    expect(visible(tester, 109), isTrue);
    expect(visible(tester, 101), isFalse);

    // And back to the tales, which start at the first.
    await tester.tapAndSettle(const Key('book-tales'));
    expect(visible(tester, 1), isTrue);
  });

  testWidgets('tapping the name opens the stage too', (tester) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tap(find.textContaining('1. ${stages.first.name}'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('story-text')), findsOneWidget);
  });
}
