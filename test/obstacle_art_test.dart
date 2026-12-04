import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/models.dart';
import 'package:word_game/ui/obstacle_art.dart';
import 'package:word_game/ui/screens/stage_screen.dart';
import 'package:word_game/ui/svg_art.dart';
import 'package:word_game/ui/theme.dart';

import 'shared/ui_driver.dart';
import 'support.dart';
import 'widget_test.dart' show loadFonts, start;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('every obstacle of both books has a small square painting', () async {
    expect(paintedObstacles.keys.toSet(), {for (final s in allStages) s.id});
    for (final stage in allStages) {
      final count = stage.steps.whereType<ObstacleStep>().length;
      expect(paintedObstacles[stage.id], count, reason: 'stage ${stage.id}');
      for (var step = 0; step < stage.steps.length; step++) {
        // Pictures are numbered by step: the obstacles must come first.
        expect(stage.steps[step] is ObstacleStep, step < count);
        final asset = obstaclePainting(stage.id, step);
        expect(asset == null, step >= count);
        if (asset == null) continue;
        final data = await rootBundle.load(asset);
        expect(
          data.lengthInBytes,
          inInclusiveRange(1000, 200 * 1024),
          reason: asset,
        );
        // The width and height stored in a PNG's first block.
        expect(data.getUint32(16), 420, reason: asset);
        expect(data.getUint32(20), 420, reason: asset);
      }
    }
    expect(obstaclePainting(999, 0), isNull);
    expect(obstaclePainting(1, -1), isNull);
  });

  /// The painting on the card, found by where its file lives.
  String shown(WidgetTester tester) => tester
      .widgetList<Image>(find.byType(Image))
      .map((i) => i.image)
      .whereType<AssetImage>()
      .map((i) => i.assetName)
      .singleWhere((name) => name.startsWith('assets/images/obstacles/'));

  for (final (stage, book) in [(1, null), (101, 'book-chronicle')]) {
    testWidgets('each step of stage $stage shows its own painting', (
      tester,
    ) async {
      await start(tester);
      await tester.tapAndSettle(const Key('play'));
      if (book != null) await tester.tapAndSettle(Key(book));
      await tester.tapAndSettle(Key('stage-$stage'));
      await tester.tapAndSettle(const Key('story-skip'));
      for (var step = 1; step <= 4; step++) {
        expect(
          shown(tester),
          'assets/images/obstacles/obstacle_${stage}_$step.png',
        );
        expect(find.byType(ArtView), findsNothing);
        await solveObstacle(tester);
        await tester.tapAndSettle(const Key('continue'));
      }
      expect(find.byKey(const Key('intent')), findsOneWidget);
    });
  }

  testWidgets('an obstacle without a painting keeps its drawing', (
    tester,
  ) async {
    // Every stage of the game is painted: this one is not part of it.
    final unpainted = Stage(
      id: 999,
      tale: stages.first.tale,
      scene: stages.first.scene,
      steps: stages.first.steps,
    );
    final state = AppState(
      dictionary: realDictionary,
      art: realArt(),
      store: MemoryStore(),
      random: Random(1),
    );
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: ArtScope(
          library: state.art,
          child: MaterialApp(
            theme: appTheme(Brightness.dark),
            home: StageScreen(stage: unpainted, skipIntro: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cipher')), findsOneWidget);
    expect(find.byType(ArtView), findsOneWidget);
  });
}
