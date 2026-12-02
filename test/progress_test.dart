import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/board.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/models.dart';
import 'package:word_game/game/obstacle_run.dart';
import 'package:word_game/game/progress.dart';

import 'support.dart';

/// Clears every obstacle of the run, stopping at its battle.
void walkPath(StageRun run) {
  while (run.step is ObstacleStep) {
    run.completeObstacle();
  }
}

void main() {
  test('a new player', () {
    final p = Progress();
    expect(p.gold, 30);
    expect(p.level, 1);
    expect(p.stats.maxHp, 100);
    expect(p.stats.strength, 1);
    expect(p.isUnlocked(stages[0]), isTrue);
    expect(p.isUnlocked(stages[1]), isFalse);
  });

  test('each book opens its own first stage', () {
    final p = Progress();
    expect(p.isUnlocked(chronicle.first), isTrue);
    p.cleared.add(101);
    expect(p.isUnlocked(stages[1]), isFalse);
    final run = StageRun(chronicle.first, Progress());
    walkPath(run);
    run.completeBattle(heroHp: 10, goldLeft: run.gold);
    expect(run.complete().item?.id, 'bow');
  });

  test('buying equips and changes the stats', () {
    final p = Progress(gold: 100);
    expect(p.buy(itemById('axe')), isTrue);
    expect(p.gold, 70);
    expect(p.stats.strength, 2);
    expect(p.buy(itemById('axe')), isFalse, reason: 'already owned');
    expect(p.buy(itemById('sword')), isFalse, reason: 'too expensive');
    expect(p.gold, 70);
    p.buy(itemById('bow'));
    expect(p.stats.strength, 3, reason: 'one weapon at a time');
    p.equip(itemById('axe'));
    expect(p.stats.strength, 2);
    p.unequip(Slot.weapon);
    expect(p.stats.strength, 1);
    p.equip(itemById('mail'));
    expect(p.equipped, isEmpty, reason: 'not owned');
  });

  test('levels raise health and strength', () {
    final p = Progress(xp: 230);
    expect(p.level, 3);
    expect(p.xpIntoLevel, 30);
    expect(p.stats.maxHp, 120);
    expect(p.stats.strength, 3);
  });

  test('clearing a stage commits rewards once', () {
    final p = Progress(cleared: {1});
    final run = StageRun(stages[1], p);
    walkPath(run);
    expect(p.gold, 30, reason: 'not committed yet');
    run.completeBattle(heroHp: 50, goldLeft: run.gold);
    final reward = run.complete();
    expect(reward.gold, 4 * 5 + 20);
    expect(reward.xp, 4 * 10 + 40);
    expect(reward.item?.id, 'axe');
    expect(p.gold, 70);
    expect(p.xp, 80);
    expect(p.equipped[Slot.weapon], 'axe');
    expect(p.isUnlocked(stages[2]), isTrue);

    final again = StageRun(stages[1], p);
    walkPath(again);
    again.completeBattle(heroHp: 50, goldLeft: again.gold);
    expect(again.complete().item, isNull);
  });

  test('battle rewards include gold spent and earned inside it', () {
    final p = Progress();
    final run = StageRun(stages[0], p);
    walkPath(run);
    // 10 of the 50 gold in hand were spent in the battle, 5 earned.
    run.completeBattle(heroHp: 40, goldLeft: 45, bonusGold: 5);
    final reward = run.complete();
    expect(reward.gold, 20 + 20 + 5);
    expect(p.gold, 65);
  });

  test('boss prize and level up', () {
    final p = Progress(cleared: {1, 2, 3, 4});
    final run = StageRun(stages[4], p);
    walkPath(run);
    run.completeBattle(heroHp: 1, goldLeft: run.gold);
    final reward = run.complete();
    expect(reward.gold, 20 + 50);
    expect(reward.xp, 40 + 100);
    expect(reward.levelledUp, isTrue);
  });

  test('an unfinished attempt leaves progress untouched', () {
    final p = Progress(cleared: {1, 2});
    StageRun(stages[2], p).completeObstacle();
    expect(p.gold, 30);
    expect(p.xp, 0);
  });

  test('progress survives saving', () async {
    final store = MemoryStore();
    final state = AppState(
      dictionary: realDictionary,
      art: realArt(),
      store: store,
    );
    state.progress
      ..gold = 99
      ..xp = 150
      ..cleared.add(1);
    state.progress.buy(itemById('cap'));
    await state.commit();
    final restored = Progress.fromJson(
      jsonDecode(store.value!) as Map<String, dynamic>,
    );
    expect(restored.toJson(), state.progress.toJson());
    await state.reset();
    expect(state.progress.gold, 30);
  });

  test('a save with unknown or invalid content is cleaned', () {
    final p = Progress.fromJson({
      'gold': -5,
      'owned': ['axe', 'laser'],
      'equipped': {'weapon': 'laser', 'helmet': 'cap'},
    });
    expect(p.gold, 0);
    expect(p.owned, {'axe'});
    expect(p.equipped, isEmpty);
  });

  test('the cipher is paid for from the stage purse and kept on a win', () {
    final progress = Progress(gold: 12);
    final run = StageRun(stages.first, progress);
    expect(run.spendGold(cipherCost), isTrue);
    expect(run.gold, 7);
    expect(run.spendGold(cipherCost), isTrue);
    expect(run.spendGold(cipherCost), isFalse, reason: 'only 2 coins left');
    expect(run.gold, 2);
    expect(progress.gold, 12, reason: 'nothing is saved before the win');
    walkPath(run);
    run.completeBattle(heroHp: 10, goldLeft: run.gold);
    run.complete();
    expect(progress.gold, 2 + 4 * obstacleGold + 20);
  });

  test('obstacle: wrong words are free and hints appear', () {
    final run = ObstacleRun(
      obstacle: (stages[3].steps[1] as ObstacleStep).obstacle,
      dealer: BoardDealer(realDictionary, FixedRandom(0)),
      random: FixedRandom(0),
    );
    final board = run.board;
    for (var i = 1; i <= 6; i++) {
      expect(run.submit([0]), isFalse);
      expect(run.hint == null, i < 3);
    }
    expect(run.hint, contains(run.planted));
    expect(run.board, same(board));
    final picks = <int>[];
    for (final letter in run.planted.split('')) {
      picks.add(
        List.generate(
          10,
          (i) => i,
        ).firstWhere((i) => board[i].letter == letter && !picks.contains(i)),
      );
    }
    expect(run.submit(picks), isTrue);
    expect(run.solvedWith, run.planted);
  });
}
