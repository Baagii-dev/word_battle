import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/battle.dart';
import 'package:word_game/game/data.dart';

import 'shared/bot.dart';
import 'support.dart';

void main() {
  group('a rejected word costs nothing', () {
    for (final (name, word) in [('too short', 'ЭМ'), ('not a word', 'ЩЩЩ')]) {
      test(name, () {
        final b = battleWith();
        final intent = b.intent;
        final report = play(b, word);
        expect(report.accepted, isFalse);
        expect(b.turn, 1);
        expect(b.heroHp, 100);
        expect(b.enemyHp, dummy.maxHp);
        expect(b.intent, same(intent));
        expect(b.wordAt([0, 1]), word.substring(0, 2));
      });
    }

    test('breaking the boss rule', () {
      final b = battleWith(enemy: lobsogoldoi);
      expect(play(b, 'НОМ').error, lobsogoldoi.rule.description);
      expect(b.turn, 1);
      final mangas = battleWith(enemy: blackMangas);
      expect(play(mangas, 'СҮХ').accepted, isFalse);
      expect(play(mangas, 'ЖАД').accepted, isTrue);
    });

    test('using one tile twice', () {
      final b = battleWith()..board = boardOf('АВ');
      expect(b.submit([0, 0, 1]).accepted, isFalse);
      expect(b.submit([0, 1, 99]).accepted, isFalse);
    });
  });

  test('a word damages the enemy, then the enemy answers', () {
    final b = battleWith();
    final report = play(b, 'НОМ');
    expect(report.dealt, 35);
    expect(b.enemyHp, 965);
    expect(b.heroHp, 100 - 11); // 12 attack − 1 defense
    expect(b.turn, 2);
    expect(b.board, hasLength(10));
  });

  test('the shield absorbs first and lasts between turns', () {
    final b = battleWith();
    play(b, 'ХУЯГ'); // shield 4 × 8 + 4 = 36
    expect(b.heroShield, 36 - 11);
    expect(b.heroHp, 100);
    play(b, 'НОМ');
    expect(b.heroShield, 36 - 22);
    expect(b.heroHp, 100);
  });

  test('healing stops at maximum health', () {
    final b = battleWith(heroHp: 90);
    play(b, 'РАШААН');
    expect(b.heroHp, 100 - 11);
  });

  test('enemy guard blocks damage until its next action', () {
    final b = battleWith(roll: 70);
    expect(b.intent.kind, IntentKind.guard);
    play(b, 'НОМ');
    expect(b.enemyShield, 20);
    expect(play(b, 'АВДАР').dealt, 55 - 20);
    expect(b.enemyShield, 0);
  });

  test('weapon words pass through the guard', () {
    final b = battleWith(roll: 70);
    play(b, 'НОМ');
    expect(play(b, 'ЖАД').dealt, 35 + 15); // Ж is rare
  });

  test('guarding never happens twice in a row', () {
    final b = battleWith(roll: 70);
    play(b, 'НОМ');
    expect(b.intent.kind, IntentKind.attack);
  });

  test('charging is followed by a double strength attack', () {
    final b = battleWith(roll: 90);
    expect(b.intent.kind, IntentKind.charge);
    play(b, 'НОМ');
    expect(b.heroHp, 100);
    expect(b.intent.kind, IntentKind.heavy);
    expect(b.intent.value, 24);
    play(b, 'АВДАР');
    expect(b.heroHp, 100 - 23);
  });

  test('fire burns at the end of two turns', () {
    final b = battleWith();
    play(b, 'ГАЛ'); // 35 × 1.3 × 1.5 = 68.25
    expect(b.enemyHp, 1000 - 68 - 10);
    play(b, 'НОМ');
    expect(b.enemyHp, 1000 - 68 - 10 - 35 - 10);
    play(b, 'АВДАР');
    expect(b.enemyHp, 1000 - 68 - 10 - 35 - 10 - 55);
  });

  test('poison lasts three turns', () {
    final b = battleWith();
    play(b, 'ХОР');
    play(b, 'НОМ');
    play(b, 'АВДАР');
    play(b, 'МОРЬ');
    expect(b.poison, 0);
    // Four words plus three poison ticks.
    expect(b.enemyHp, 1000 - 35 - 35 - 55 - 60 - 24);
  });

  test('a resisted element leaves no status', () {
    final b = battleWith(enemy: lobsogoldoi);
    expect(b.burn, 0);
    final mangas = battleWith(enemy: blackMangas);
    play(mangas, 'ХОР');
    expect(mangas.poison, 0);
  });

  test('ice costs the enemy one action and cannot repeat for three turns', () {
    final b = battleWith();
    play(b, 'ЦАС');
    expect(b.heroHp, 100);
    for (final word in ['МӨС', 'ХҮЙТЭН']) {
      play(b, word);
      expect(b.frozen, isFalse);
    }
    expect(b.heroHp, 100 - 22);
    play(b, 'НОМ');
    play(b, 'ЦАС');
    expect(b.heroHp, 100 - 33, reason: 'frozen again on turn five');
  });

  test('freezing a charged attack cancels it', () {
    final b = battleWith(roll: 90);
    play(b, 'НОМ');
    expect(b.intent.kind, IntentKind.heavy);
    (b.random as FixedRandom).roll = 0;
    play(b, 'ЦАС');
    expect(b.heroHp, 100);
    expect(b.intent.kind, IntentKind.attack);
  });

  test('a frozen boss still hits, at half strength', () {
    final b = battleWith(enemy: blackMangas);
    play(b, 'ЦАС');
    expect(b.heroHp, 100 - (blackMangas.attack ~/ 2 - 1));
  });

  test('winning stops the enemy turn and clears the shield', () {
    final b = battleWith()..enemyHp = 10;
    b.heroShield = 20;
    play(b, 'НОМ');
    expect(b.outcome, BattleOutcome.victory);
    expect(b.heroHp, 100);
    expect(b.heroShield, 0);
    expect(b.enemyHp, 0);
    expect(play(b, 'НОМ').accepted, isFalse);
    expect(b.shuffle().accepted, isFalse);
  });

  test('burn can finish the enemy', () {
    final b = battleWith()..enemyHp = 70;
    play(b, 'ГАЛ');
    expect(b.outcome, BattleOutcome.victory);
  });

  test('the hero can lose', () {
    final b = battleWith(heroHp: 5);
    play(b, 'НОМ');
    expect(b.heroHp, 0);
    expect(b.outcome, BattleOutcome.defeat);
  });

  group('curse', () {
    // A roll of 45 makes a cursing enemy choose the curse.
    Battle cursing() => battleWith(enemy: lobsogoldoi, roll: 45);

    test('is announced, hits, and locks two tiles for one turn', () {
      final b = cursing();
      expect(b.intent.kind, IntentKind.curse);
      play(b, 'АВДАР');
      expect(b.heroHp, 100 - (lobsogoldoi.attack - 1));
      expect(b.cursed, hasLength(2));
      expect(
        b.dealer.isPlayable(b.board, b.enemy.rule, blocked: b.cursed),
        isTrue,
      );
      // The same enemy never curses twice in a row.
      expect(b.intent.kind, IntentKind.attack);
      final locked = b.cursed.first;
      final report = b.submit([locked]);
      expect(report.error, contains('Хараагдсан'));
      expect(b.preview([locked]), isNull);
      expect(b.turn, 2);
      b.shuffle();
      expect(b.cursed, isEmpty);
    });

    test('swapping a cursed tile frees it', () {
      final b = cursing()..gold = 10;
      play(b, 'АВДАР');
      final locked = b.cursed.first;
      expect(b.swap(locked).accepted, isTrue);
      expect(b.cursed, isNot(contains(locked)));
    });

    test('only some enemies curse', () {
      final b = battleWith(enemy: dummy, roll: 45);
      expect(b.intent.kind, IntentKind.attack);
    });
  });

  group('hint', () {
    test('points at a playable word without using the turn', () {
      final b = battleWith(gold: 3)..board = boardOf('НОМГАЛ');
      final report = b.hint();
      expect(report.accepted, isTrue);
      final word = report.hinted!;
      expect(report.messages.single, contains('${word.length} үсэг'));
      expect(report.messages.single, contains('Санамж: ${word[0]}'));
      expect(b.dealer.dictionary.common, contains(word));
      expect(picksFor(word, [for (final t in b.board) t.letter]), isNotNull);
      expect((b.turn, b.gold, b.hintsLeft, b.heroHp), (1, 3, 2, 100));
    });

    test('runs out after three', () {
      final b = battleWith();
      for (var i = 0; i < 3; i++) {
        expect(b.hint().accepted, isTrue);
      }
      expect(b.hint().error, 'Санамж дууссан');
    });

    test('follows the boss rule', () {
      final b = battleWith(enemy: lobsogoldoi);
      expect(b.hint().hinted!.length, greaterThanOrEqualTo(5));
    });
  });

  group('gold', () {
    test('shuffle costs 15 and uses the turn', () {
      final b = battleWith(gold: 20);
      expect(b.shuffle().accepted, isTrue);
      expect(b.gold, 5);
      expect(b.turn, 2);
      expect(b.heroHp, 89);
    });

    test('shuffle is free when 15 cannot be paid', () {
      final b = battleWith(gold: 14);
      expect(b.shufflePrice, 0);
      b.shuffle();
      expect(b.gold, 14);
      expect(b.turn, 2);
    });

    test('swap costs 5, keeps the turn, once per turn', () {
      final b = battleWith(gold: 30);
      expect(b.swap(0).accepted, isTrue);
      expect(b.gold, 25);
      expect(b.turn, 1);
      expect(b.heroHp, 100);
      expect(b.swap(1).accepted, isFalse);
      expect(b.gold, 25);
      play(b, 'НОМ');
      expect(b.canSwap, isTrue);
    });

    test('swap needs gold', () {
      final b = battleWith(gold: 4);
      expect(b.canSwap, isFalse);
      expect(b.swap(0).accepted, isFalse);
      expect(b.gold, 4);
    });

    test('one long word bonus per battle', () {
      final b = battleWith();
      play(b, 'БАМБАЙ');
      play(b, 'РАШААН');
      expect(b.gold, 5);
    });
  });
}
