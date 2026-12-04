import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/progress.dart';
import 'package:word_game/ui/battle_hero.dart';
import 'package:word_game/ui/scenes.dart';
import 'package:word_game/ui/screens/result_screen.dart';
import 'package:word_game/ui/svg_art.dart';
import 'package:word_game/ui/theme.dart';

import 'shared/ui_driver.dart';
import 'support.dart';
import 'widget_test.dart' show loadFonts, start;

/// The result screen on its own.
Future<void> pumpResult(
  WidgetTester tester,
  ResultScreen screen, {
  Size size = const Size(393, 852),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final state = AppState(
    dictionary: realDictionary,
    art: realArt(),
    store: MemoryStore(),
  );
  await tester.pumpWidget(
    AppScope(
      state: state,
      child: ArtScope(
        library: state.art,
        child: MaterialApp(theme: appTheme(Brightness.light), home: screen),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// A victory with everything the reward card can hold.
ResultScreen bigVictory() => ResultScreen.victory(
  stage: stages.first,
  reward: StageReward(
    gold: 45,
    xp: 80,
    item: itemById('helmet'),
    levelledUp: true,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  testWidgets('an obstacle is met by the painted hero', (tester) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await tester.tapAndSettle(const Key('story-skip'));
    expect(find.byKey(const Key('cipher')), findsOneWidget);
    expect(find.byType(SceneBackdrop), findsOneWidget);
    expect(find.byType(BattleHeroPicture), findsOneWidget);
    // The obstacle itself is painted too, not drawn.
    expect(find.byType(ArtView), findsNothing);
  });

  testWidgets('victory shows the hero and what was won', (tester) async {
    await pumpResult(tester, bigVictory());
    expect(find.text('ЯЛАЛТ!'), findsOneWidget);
    expect(find.byType(BattleHeroPicture), findsOneWidget);
    expect(find.text('+45'), findsOneWidget);
    expect(find.text('+80'), findsOneWidget);
    expect(find.textContaining('Шинэ хэрэгсэл'), findsOneWidget);
    expect(find.textContaining('Түвшин ахилаа'), findsOneWidget);
  });

  testWidgets('defeat shows the enemy still standing', (tester) async {
    await pumpResult(tester, ResultScreen.defeat(stage: stages.first));
    expect(find.text('ЯЛАГДЛАА'), findsOneWidget);
    expect(find.byType(EnemyPicture), findsOneWidget);
    expect(find.byType(BattleHeroPicture), findsOneWidget);
    expect(find.byKey(const Key('retry')), findsOneWidget);
  });

  for (final (name, size, scale) in [
    ('small phone', const Size(320, 568), 1.0),
    ('large text', const Size(375, 667), 2.0),
    ('tablet', const Size(820, 1180), 1.0),
  ]) {
    testWidgets('both results fit: $name', (tester) async {
      await pumpResult(tester, bigVictory(), size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      await pumpResult(
        tester,
        ResultScreen.defeat(stage: stages[4]),
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
