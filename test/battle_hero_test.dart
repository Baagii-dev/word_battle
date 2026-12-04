import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/models.dart';
import 'package:word_game/ui/battle_hero.dart';
import 'package:word_game/ui/scenes.dart';
import 'package:word_game/ui/screens/story_view.dart';
import 'package:word_game/ui/svg_art.dart';
import 'package:word_game/ui/theme.dart';

import 'shared/ui_driver.dart';
import 'support.dart';
import 'widget_test.dart' show loadFonts, start;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  Future<void> pumpHero(
    WidgetTester tester, {
    required int turn,
    bool attacked = false,
    bool struck = false,
    bool defeated = false,
    bool still = false,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: Center(
            child: LivingFigure(
              turn: turn,
              attacked: attacked,
              struck: struck,
              defeated: defeated,
              child: const BattleHeroPicture(size: 150),
            ),
          ),
        ),
      ),
    ),
  );

  Transform transform(WidgetTester tester, String key) =>
      tester.widget<Transform>(find.byKey(Key(key)));
  double dx(WidgetTester tester) =>
      transform(tester, 'hero-move').transform.getTranslation().x;
  double height(WidgetTester tester) =>
      transform(tester, 'hero-breath').transform.entry(1, 1);
  bool flashing(WidgetTester tester) =>
      tester
          .widget<ColorFiltered>(find.byKey(const Key('hero-flash')))
          .colorFilter !=
      ColorFilter.mode(Colors.red.withValues(alpha: 0), BlendMode.srcATop);
  double opacity(WidgetTester tester) => tester
      .widget<Opacity>(
        find
            .ancestor(
              of: find.byKey(const Key('hero-move')),
              matching: find.byType(Opacity),
            )
            .first,
      )
      .opacity;

  /// Starts what was just scheduled, then runs it for [time].
  Future<void> after(WidgetTester tester, int time) async {
    await tester.pump();
    await tester.pump(Duration(milliseconds: time));
  }

  test('the hero picture ships with the app', () async {
    final data = await rootBundle.load(battleHeroAsset);
    expect(data.lengthInBytes, inInclusiveRange(1000, 800 * 1024));
  });

  testWidgets('stands on the ground line of the drawn art', (tester) async {
    await pumpHero(tester, turn: 0);
    final square = tester.getRect(find.byType(BattleHeroPicture));
    final picture = tester.getRect(find.byType(Image));
    expect(picture.bottom, closeTo(square.bottom - 150 * 9 / 120, 0.1));
  });

  testWidgets('rests, then breathes, and the screen still settles', (
    tester,
  ) async {
    await pumpHero(tester, turn: 0);
    await tester.pumpAndSettle();
    expect(height(tester), 1);

    await tester.pump(const Duration(milliseconds: 1200));
    await after(tester, 900);
    expect(height(tester), greaterThan(1.01));
    await tester.pumpAndSettle();
    expect(height(tester), closeTo(1, 0.001));
  });

  testWidgets('lunges first, flashes when the enemy answers', (tester) async {
    await pumpHero(tester, turn: 0);
    await pumpHero(tester, turn: 1, attacked: true, struck: true);
    await after(tester, 200);
    expect(dx(tester), greaterThan(20));
    expect(flashing(tester), isFalse);

    await tester.pump(const Duration(milliseconds: 400));
    expect(flashing(tester), isTrue);

    await tester.pumpAndSettle();
    expect(dx(tester), 0);
    expect(flashing(tester), isFalse);
  });

  testWidgets('falls after the last blow and stays down', (tester) async {
    await pumpHero(tester, turn: 0);
    await pumpHero(tester, turn: 1, struck: true, defeated: true);
    await tester.pumpAndSettle();
    expect(opacity(tester), closeTo(0.4, 0.01));

    await tester.pump(const Duration(seconds: 4));
    expect(height(tester), 1, reason: 'no breathing once defeated');
  });

  testWidgets('a defeat in the middle of a breath ends the breath', (
    tester,
  ) async {
    await pumpHero(tester, turn: 0);
    await tester.pump(const Duration(milliseconds: 1200));
    await after(tester, 900);
    await pumpHero(tester, turn: 1, struck: true, defeated: true);
    await tester.pumpAndSettle();
    expect(height(tester), 1);
  });

  testWidgets('keeps still when the phone asks for less motion', (
    tester,
  ) async {
    await pumpHero(tester, turn: 0, still: true);
    await pumpHero(tester, turn: 1, attacked: true, still: true);
    await after(tester, 200);
    expect(dx(tester), 0);
    await tester.pump(const Duration(seconds: 2));
    await after(tester, 900);
    expect(height(tester), 1);

    await pumpHero(tester, turn: 2, defeated: true, still: true);
    await tester.pump();
    expect(opacity(tester), closeTo(0.4, 0.01));
  });

  testWidgets('the battle screen shows the painted hero', (tester) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await reachBattle(tester);
    expect(find.byType(BattleHeroPicture), findsOneWidget);

    await tester.tapAndSettle(const Key('shuffle'));
    expect(find.byType(BattleHeroPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('every enemy and setting has a painting that stays small', () async {
    final enemies = [
      for (final stage in allStages)
        for (final step in stage.steps.whereType<BattleStep>()) step.enemy,
    ];
    for (final enemy in enemies) {
      expect(paintedEnemies, contains(enemy.art), reason: enemy.name);
    }
    for (final asset in [
      for (final art in paintedEnemies.keys) enemyAsset(art),
      for (final scene in Scene.values) backdropAsset(scene),
    ]) {
      final data = await rootBundle.load(asset);
      expect(
        data.lengthInBytes,
        inInclusiveRange(1000, 800 * 1024),
        reason: asset,
      );
    }
  });

  test('the portraits know the shape of their pictures', () async {
    for (final MapEntry(key: art, value: painting) in paintedEnemies.entries) {
      final data = await rootBundle.load(enemyAsset(art));
      // The width and height stored in a PNG's first block.
      final width = data.getUint32(16), height = data.getUint32(20);
      expect(painting.aspect, closeTo(width / height, 0.01), reason: art);
    }
  });

  testWidgets('the first stage is fought against the painted wolf', (
    tester,
  ) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await reachBattle(tester);
    expect(find.byType(LivingFigure), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(EnemyPicture),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
  });

  testWidgets('an enemy without a painting is still drawn', (tester) async {
    await tester.pumpWidget(
      ArtScope(
        library: realArt(),
        child: const Center(
          child: EnemyPicture(art: 'rabbit', width: 150, height: 150),
        ),
      ),
    );
    expect(find.byType(ArtView), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('the enemy is struck first, then lunges to the left', (
    tester,
  ) async {
    Future<void> pump(int turn) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: LivingFigure(
            turn: turn,
            attacked: turn > 0,
            struck: turn > 0,
            defeated: false,
            mirrored: true,
            answers: true,
            child: const SizedBox.square(dimension: 150),
          ),
        ),
      ),
    );
    await pump(0);
    await pump(1);
    await after(tester, 200);
    expect(flashing(tester), isTrue);

    await tester.pump(const Duration(milliseconds: 400));
    expect(flashing(tester), isFalse);
    expect(dx(tester), lessThan(-20));
    await tester.pumpAndSettle();
    expect(dx(tester), 0);
  });

  testWidgets('a story page without its own picture shows the two foes', (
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
            home: StoryView(stage: unpainted, outro: false, onDone: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('story-text')), findsOneWidget);
    expect(find.byKey(const Key('story-picture')), findsNothing);
    expect(find.byType(BattleHeroPicture), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EnemyPicture),
        matching: find.byType(Image),
      ),
      // A foe with a glow is its picture twice.
      findsWidgets,
    );
  });
}
