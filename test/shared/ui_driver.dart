// Drives the real UI the way a player would; also used on a device.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/models.dart';
import 'package:word_game/ui/widgets.dart';

import 'bot.dart';

extension Taps on WidgetTester {
  Future<void> tapAndSettle(Key key) async {
    await tap(find.byKey(key));
    await pumpAndSettle();
  }

  /// Presses «Тоглох». A first-time player reads the guide through, as in the
  /// game.
  Future<void> play() async {
    await tapAndSettle(const Key('play'));
    if (find.byKey(const Key('guide-start')).evaluate().isNotEmpty) {
      await tapAndSettle(const Key('guide-start'));
    }
  }
}

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

/// The letters on screen; a cursed tile shows as «#» because it cannot be used.
List<String> visibleTiles(WidgetTester tester) => [
  for (var i = 0; i < 10; i++)
    switch (tester.widget<LetterTile>(find.byKey(Key('tile-$i')).last)) {
      LetterTile(cursed: true) => '#',
      final tile => tile.letter,
    },
];

/// Opens the pages' end and clears obstacles until a battle is on screen.
Future<void> reachBattle(WidgetTester tester) async {
  for (var move = 0; move < 40; move++) {
    if (_shows(const Key('intent'))) return;
    if (_shows(const Key('story-skip'))) {
      await tester.tapAndSettle(const Key('story-skip'));
    } else if (_shows(const Key('continue'))) {
      await tester.tapAndSettle(const Key('continue'));
    } else {
      await solveObstacle(tester);
    }
  }
  fail('No battle was reached');
}

/// Spells the obstacle's word from the tiles on screen.
Future<void> solveObstacle(WidgetTester tester) async {
  await _clear(tester);
  final tiles = visibleTiles(tester);
  final picks = _currentObstacle()!.solutions
      .map((w) => picksFor(w, tiles))
      .nonNulls
      .first;
  for (final index in picks) {
    await tester.tapAndSettle(Key('tile-$index'));
  }
  await tester.tapAndSettle(const Key('attack'));
}

bool _shows(Key key) => find.byKey(key).evaluate().isNotEmpty;

/// Plays the open stage until its result screen appears.
Future<void> playStage(
  WidgetTester tester,
  AppState state, {
  int maxMoves = 160,
}) async {
  const result = Key('to-map');
  for (var move = 0; move < maxMoves; move++) {
    if (_shows(result)) return;
    if (_shows(const Key('story-skip'))) {
      await tester.tapAndSettle(const Key('story-skip'));
      continue;
    }
    if (_shows(const Key('continue'))) {
      await tester.tapAndSettle(const Key('continue'));
      continue;
    }
    if (_currentObstacle() != null) {
      await solveObstacle(tester);
    } else {
      await playTurn(tester, state);
    }
  }
  fail('The stage did not finish in $maxMoves moves');
}

/// One battle turn: the best word on screen, or a shuffle.
Future<void> playTurn(WidgetTester tester, AppState state) async {
  await _clear(tester);
  final picks = _bestWord(tester, state, visibleTiles(tester));
  if (picks == null) {
    await tester.tapAndSettle(const Key('shuffle'));
    return;
  }
  for (final index in picks) {
    await tester.tapAndSettle(Key('tile-$index'));
  }
  await tester.tapAndSettle(const Key('attack'));
}

Future<void> _clear(WidgetTester tester) async {
  if (!_shows(const Key('picked-0'))) return;
  await tester.tapAndSettle(const Key('clear'));
}

Obstacle? _currentObstacle() {
  for (final stage in allStages) {
    for (final step in stage.steps.whereType<ObstacleStep>()) {
      if (find.text(step.obstacle.name).evaluate().isNotEmpty) {
        return step.obstacle;
      }
    }
  }
  return null;
}

/// The longest common word the enemy accepts, found only from what is on
/// screen: a rejected word leaves the message line unchanged.
List<int>? _bestWord(WidgetTester tester, AppState state, List<String> tiles) {
  final enemy = [
    for (final stage in allStages)
      for (final step in stage.steps.whereType<BattleStep>()) step.enemy,
  ].firstWhere((e) => find.text(e.name).evaluate().isNotEmpty);
  final words = state.dictionary.common.where(enemy.rule.allows).toList()
    ..sort((a, b) {
      int score(String w) =>
          (effectOf(w) == enemy.weakness ? 100 : 0) + w.length;
      return score(b).compareTo(score(a));
    });
  return words.map((w) => picksFor(w, tiles)).nonNulls.firstOrNull;
}
