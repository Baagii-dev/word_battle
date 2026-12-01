// A simple automatic player, shared by widget, balance and device tests.
import 'package:word_game/game/battle.dart';
import 'package:word_game/game/board.dart';
import 'package:word_game/game/letters.dart';
import 'package:word_game/game/models.dart';

/// Board positions spelling [word], or null if the tiles cannot.
List<int>? picksFor(String word, List<String> tiles) {
  final picks = <int>[];
  for (var i = 0; i < word.length; i++) {
    final index = Iterable<int>.generate(tiles.length)
        .where((t) => tiles[t] == word[i] && !picks.contains(t))
        .firstOrNull;
    if (index == null) return null;
    picks.add(index);
  }
  return picks;
}

/// The strongest of [words] that [battle] accepts right now.
List<int>? bestPicks(Battle battle, Iterable<String> words) {
  final tiles = [
    for (final (i, Tile t) in battle.board.indexed)
      battle.cursed.contains(i) ? '#' : t.letter,
  ];
  final counts = letterCounts(tiles);
  final rule = battle.enemy.rule;
  List<int>? best;
  var bestScore = -1;
  for (final word in words) {
    if (!rule.allows(word) || !canSpell(word, counts)) continue;
    final picks = picksFor(word, tiles)!;
    final power = battle.preview(picks);
    if (power == null) continue;
    // Healing and shielding matter more when health is low.
    final hurt = battle.heroHp < battle.stats.maxHp / 2;
    final score =
        power.damage +
        (power.shield + power.heal) * (hurt ? 2 : 0) +
        (power.effect == Effect.fire || power.effect == Effect.poison ? 15 : 0);
    if (score > bestScore) {
      best = picks;
      bestScore = score;
    }
  }
  return best;
}
