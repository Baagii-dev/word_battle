// Simulates many games to see whether the starting numbers are playable.
// Run with: flutter test test/balance_test.dart
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/battle.dart';
import 'package:word_game/game/board.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/models.dart';
import 'package:word_game/game/progress.dart';

import 'shared/bot.dart';
import 'support.dart';

const games = 200;

/// Plays one battle; returns it finished.
Battle fight(
  Enemy enemy,
  HeroStats stats,
  Iterable<String> words,
  Random r, {
  required bool random,
}) {
  final battle = Battle(
    enemy: enemy,
    stats: stats,
    dealer: BoardDealer(realDictionary, r),
    gold: 30,
    random: r,
  );
  while (!battle.isOver) {
    expect(battle.turn, lessThan(300), reason: 'a battle must end');
    List<int>? picks;
    if (random) {
      final tiles = [
        for (final (i, t) in battle.board.indexed)
          battle.cursed.contains(i) ? '#' : t.letter,
      ];
      final playable = [
        for (final w in words)
          if (enemy.rule.allows(w) && picksFor(w, tiles) != null) w,
      ];
      if (playable.isNotEmpty) {
        picks = picksFor(playable[r.nextInt(playable.length)], tiles);
      }
    } else {
      picks = bestPicks(battle, words);
    }
    if (picks == null) {
      battle.shuffle();
    } else {
      expect(battle.submit(picks).accepted, isTrue);
    }
  }
  return battle;
}

/// The stats a player has on reaching a stage if they only use stage rewards.
HeroStats statsBefore(int stageId) {
  final progress = Progress();
  // Each book is balanced from a fresh start, in its own order.
  final book = stagesOf(stageId > 100 ? Book.chronicle : Book.tales);
  for (final stage in book.where((s) => s.id < stageId)) {
    final run = StageRun(stage, progress);
    while (!run.finished) {
      if (run.step is ObstacleStep) {
        run.completeObstacle();
      } else {
        run.completeBattle(heroHp: 1, goldLeft: run.gold);
      }
    }
    run.complete();
  }
  return progress.stats;
}

void main() {
  test('balance report', () {
    final all = [
      for (final line in File('assets/data/words.txt').readAsLinesSync())
        if (!line.startsWith('#') && line.isNotEmpty) line.toUpperCase(),
    ];
    final players = <(String, Iterable<String>, bool)>[
      ('beginner: any common word', realDictionary.common, true),
      ('good: best common word', realDictionary.common, false),
      ('expert: best dictionary word', all, false),
    ];
    final out = StringBuffer(
      '| Enemy | Player | Win rate | Average turns | HP left when winning |\n'
      '|---|---|---|---|---|\n',
    );
    final winRates = <String, double>{};
    for (final stage in allStages) {
      for (final step in stage.steps.whereType<BattleStep>()) {
        final stats = statsBefore(stage.id);
        for (final (label, words, random) in players) {
          final n = identical(words, all) ? games ~/ 4 : games;
          final r = Random(stage.id * 100 + label.length);
          var wins = 0, turns = 0, hp = 0;
          for (var i = 0; i < n; i++) {
            final b = fight(step.enemy, stats, words, r, random: random);
            turns += b.turn;
            if (b.outcome == BattleOutcome.victory) {
              wins++;
              hp += b.heroHp;
            }
          }
          winRates['${step.enemy.name}/$label'] = wins / n;
          out.writeln(
            '| ${step.enemy.name} | $label | ${(100 * wins / n).round()}% '
            '| ${(turns / n).toStringAsFixed(1)} '
            '| ${wins == 0 ? '-' : (hp / wins).round()} |',
          );
        }
      }
    }
    // ignore: avoid_print
    print(out);
    // Every enemy must be beatable by a player who picks good words.
    for (final entry in winRates.entries) {
      if (entry.key.contains('expert')) {
        expect(entry.value, greaterThan(0.5), reason: entry.key);
      }
    }
  });
}
