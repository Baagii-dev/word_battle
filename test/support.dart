import 'dart:io';
import 'dart:math';

import 'package:word_game/app_state.dart';
import 'package:word_game/game/battle.dart';
import 'package:word_game/game/board.dart';
import 'package:word_game/game/dictionary.dart';
import 'package:word_game/game/models.dart';
import 'package:word_game/ui/svg_art.dart';

/// The real word lists, read once per test file.
final GameDictionary realDictionary = GameDictionary.parse(
  File('assets/data/words.txt').readAsStringSync(),
  File('assets/data/common.txt').readAsStringSync(),
);

ArtLibrary realArt() => ArtLibrary({
  for (final name in artNames)
    name: parseSvg(File('assets/art/$name.svg').readAsStringSync()),
});

class MemoryStore implements ProgressStore {
  MemoryStore([this.value]);
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;
}

/// Always returns [roll] from nextInt(100); other calls use a seeded source.
class FixedRandom implements Random {
  FixedRandom(this.roll);
  int roll;
  final _other = Random(1);

  @override
  int nextInt(int max) => max == 100 ? roll : _other.nextInt(max);

  @override
  double nextDouble() => _other.nextDouble();

  @override
  bool nextBool() => _other.nextBool();
}

const dummy = Enemy(
  name: 'Туршилт',
  art: 'wolf',
  maxHp: 1000,
  attack: 12,
  weakness: Effect.fire,
);

/// A board spelling [letters], padded to ten tiles.
List<Tile> boardOf(String letters) {
  final all = letters.padRight(boardSize, 'А').split('');
  return [for (var i = 0; i < all.length; i++) Tile(1000 + i, all[i])];
}

/// Sets the board to start with [word] and plays it.
TurnReport play(Battle battle, String word) {
  battle.board = boardOf(word);
  return battle.submit([for (var i = 0; i < word.length; i++) i]);
}

Battle battleWith({
  Enemy enemy = dummy,
  HeroStats stats = const HeroStats(),
  int roll = 0,
  int gold = 0,
  int? heroHp,
}) => Battle(
  enemy: enemy,
  stats: stats,
  dealer: BoardDealer(realDictionary, Random(7)),
  random: FixedRandom(roll),
  gold: gold,
  heroHp: heroHp,
);
