// Getting past an obstacle (§7): no enemy, no penalty.
import 'dart:math';

import 'board.dart';
import 'models.dart';

const firstHintAfter = 3;
const fullHintAfter = 6;

/// Coins that make the sentence show which of its words clears the obstacle.
const cipherCost = 5;

class ObstacleRun {
  ObstacleRun({
    required this.obstacle,
    required BoardDealer dealer,
    int luck = 0,
    Random? random,
  }) {
    final solutions = obstacle.solutions;
    planted = solutions[(random ?? Random()).nextInt(solutions.length)];
    board = dealer.deal(seed: planted, luck: luck);
  }

  final Obstacle obstacle;

  /// The solution guaranteed to be on the board.
  late final String planted;
  late final List<Tile> board;
  int wrongAttempts = 0;
  String? solvedWith;

  /// Whether the sentence has been paid to show its answer.
  bool cipherOpen = false;

  bool get solved => solvedWith != null;

  String wordAt(List<int> picks) => picks.map((i) => board[i].letter).join();

  bool submit(List<int> picks) {
    if (solved) return true;
    final word = wordAt(picks);
    if (picks.toSet().length == picks.length &&
        obstacle.solutions.contains(word)) {
      solvedWith = word;
      return true;
    }
    wrongAttempts++;
    return false;
  }

  String? get hint {
    if (wrongAttempts >= fullHintAfter) return 'Хариу: $planted';
    if (wrongAttempts >= firstHintAfter) {
      return 'Сануулга: «${planted[0]}» үсгээр эхэлнэ (${planted.length} үсэг)';
    }
    return null;
  }
}
