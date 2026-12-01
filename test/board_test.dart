import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/board.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/letters.dart';
import 'package:word_game/game/models.dart';

import 'support.dart';

String letters(List<Tile> tiles) => tiles.map((t) => t.letter).join();

void main() {
  for (final rule in WordRule.values) {
    test('1000 new boards are playable (${rule.name})', () {
      final dealer = BoardDealer(realDictionary, Random(rule.index));
      for (var i = 0; i < 1000; i++) {
        final board = dealer.deal(rule: rule);
        expect(board, hasLength(boardSize));
        expect(dealer.isPlayable(board, rule), isTrue, reason: letters(board));
      }
    });

    test('boards stay playable through refills and swaps (${rule.name})', () {
      final random = Random(40 + rule.index);
      final dealer = BoardDealer(realDictionary, random);
      var board = dealer.deal(rule: rule);
      for (var i = 0; i < 600; i++) {
        final used = <int>{};
        while (used.length < 3 + random.nextInt(5)) {
          used.add(random.nextInt(boardSize));
        }
        final next = dealer.refill(board, used, rule: rule);
        if (!next.reshuffled) {
          for (var k = 0; k < boardSize; k++) {
            if (!used.contains(k)) expect(next.tiles[k], same(board[k]));
          }
        }
        board = next.tiles;
        expect(dealer.isPlayable(board, rule), isTrue, reason: letters(board));

        final index = random.nextInt(boardSize);
        final swapped = dealer.swap(board, index, rule: rule);
        if (!swapped.reshuffled) {
          expect(swapped.tiles[index].letter, isNot(board[index].letter));
        }
        board = swapped.tiles;
        expect(dealer.isPlayable(board, rule), isTrue, reason: letters(board));
      }
    });
  }

  test('obstacle boards always contain the solution', () {
    final dealer = BoardDealer(realDictionary, Random(3));
    for (final stage in allStages) {
      for (final step in stage.steps.whereType<ObstacleStep>()) {
        for (final word in step.obstacle.solutions) {
          for (var i = 0; i < 100; i++) {
            final board = dealer.deal(seed: word);
            expect(board, hasLength(boardSize));
            expect(
              canSpell(word, letterCounts(board.map((t) => t.letter))),
              isTrue,
              reason: '$word on ${letters(board)}',
            );
          }
        }
      }
    }
  });

  test('tile ids are unique', () {
    final dealer = BoardDealer(realDictionary, Random(5));
    final ids = [
      for (var i = 0; i < 50; i++) ...dealer.deal().map((t) => t.id),
    ];
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('golden tiles follow luck and stop at 20 percent', () {
    double share(int luck) {
      final dealer = BoardDealer(realDictionary, Random(11));
      var golden = 0;
      for (var i = 0; i < 2000; i++) {
        golden += dealer.deal(luck: luck).where((t) => t.golden).length;
      }
      return golden / 20000;
    }

    expect(share(0), 0);
    expect(share(5), closeTo(0.10, 0.01));
    expect(share(50), closeTo(0.20, 0.01));
  });
}
