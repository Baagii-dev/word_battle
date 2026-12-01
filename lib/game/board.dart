// The letter board (§5): ten tiles that always allow at least one word.
import 'dart:math';

import 'dictionary.dart';
import 'letters.dart';
import 'models.dart';

const boardSize = 10;
const _minVowels = 3;
const _minConsonants = 3;
const _refillAttempts = 5;

class Tile {
  const Tile(this.id, this.letter, {this.golden = false});

  /// Unique per dealt tile, so the UI can tell a new tile from an old one.
  final int id;
  final String letter;
  final bool golden;
}

class Refill {
  const Refill(this.tiles, {required this.reshuffled});
  final List<Tile> tiles;

  /// True when no refill could keep the board playable and all tiles changed.
  final bool reshuffled;
}

class BoardDealer {
  BoardDealer(this.dictionary, [Random? random]) : random = random ?? Random();

  final GameDictionary dictionary;
  final Random random;
  int _nextId = 0;

  /// The well known words allowed by [rule] that can be spelled without the
  /// [blocked] board positions.
  Iterable<String> playableWords(
    List<Tile> tiles,
    WordRule rule, {
    Set<int> blocked = const {},
  }) {
    final counts = letterCounts([
      for (var i = 0; i < tiles.length; i++)
        if (!blocked.contains(i)) tiles[i].letter,
    ]);
    return dictionary.common.where(
      (word) => rule.allows(word) && canSpell(word, counts),
    );
  }

  bool isPlayable(
    List<Tile> tiles,
    WordRule rule, {
    Set<int> blocked = const {},
  }) => playableWords(tiles, rule, blocked: blocked).isNotEmpty;

  /// A fresh board. [seed] forces a word onto it (obstacles); otherwise one or
  /// two well known words are planted.
  List<Tile> deal({WordRule rule = WordRule.any, int luck = 0, String? seed}) {
    final letters = <String>[];
    if (seed != null) {
      assert(seed.length <= boardSize);
      letters.addAll(seed.split(''));
    } else {
      final seeds = dictionary.common
          .where((w) => w.length <= 6 && rule.allows(w))
          .toList();
      if (seeds.isEmpty) {
        throw StateError('No seed word satisfies the rule ${rule.name}');
      }
      letters.addAll(_pick(seeds).split(''));
      final second = dictionary.common
          .where((w) => w.length <= min(6, boardSize - letters.length))
          .toList();
      if (second.isNotEmpty) letters.addAll(_pick(second).split(''));
    }
    while (letters.length < boardSize) {
      letters.add(_balancedLetter(letters, boardSize - letters.length));
    }
    letters.shuffle(random);
    return [for (final letter in letters) _tile(letter, luck)];
  }

  /// Replaces the tiles at [used] with new ones.
  Refill refill(
    List<Tile> tiles,
    Set<int> used, {
    WordRule rule = WordRule.any,
    int luck = 0,
  }) {
    for (var attempt = 0; attempt < _refillAttempts; attempt++) {
      final next = List<Tile>.of(tiles);
      final letters = [
        for (var i = 0; i < tiles.length; i++)
          if (!used.contains(i)) tiles[i].letter,
      ];
      for (final index in used) {
        final letter = _balancedLetter(letters, boardSize - letters.length);
        letters.add(letter);
        next[index] = _tile(letter, luck);
      }
      if (isPlayable(next, rule)) return Refill(next, reshuffled: false);
    }
    return Refill(deal(rule: rule, luck: luck), reshuffled: true);
  }

  /// Replaces one tile with a different letter.
  Refill swap(
    List<Tile> tiles,
    int index, {
    WordRule rule = WordRule.any,
    int luck = 0,
    Set<int> blocked = const {},
  }) {
    final old = tiles[index].letter;
    final others = [
      for (var i = 0; i < tiles.length; i++)
        if (i != index) tiles[i].letter,
    ];
    for (var attempt = 0; attempt < _refillAttempts * 4; attempt++) {
      final letter = _balancedLetter(others, 1);
      if (letter == old) continue;
      final next = List<Tile>.of(tiles)..[index] = _tile(letter, luck);
      if (isPlayable(next, rule, blocked: blocked.difference({index}))) {
        return Refill(next, reshuffled: false);
      }
    }
    return Refill(deal(rule: rule, luck: luck), reshuffled: true);
  }

  Tile _tile(String letter, int luck) => Tile(
    _nextId++,
    letter,
    golden: random.nextDouble() < min(luck * 0.02, 0.2),
  );

  /// A random letter, forced to a vowel or consonant when the [free] remaining
  /// slots are only just enough to reach the minimum of either.
  String _balancedLetter(List<String> present, int free) {
    final vowelCount = present.where(vowels.contains).length;
    final consonantCount = present.length - vowelCount;
    if (_minVowels - vowelCount >= free) return _weighted(vowels.contains);
    if (_minConsonants - consonantCount >= free) {
      return _weighted((l) => !vowels.contains(l));
    }
    return _weighted((_) => true);
  }

  String _weighted(bool Function(String) test) {
    final pool = dictionary.letterWeights.entries
        .where((e) => test(e.key))
        .toList();
    var roll = random.nextInt(pool.fold(0, (sum, e) => sum + e.value));
    for (final entry in pool) {
      roll -= entry.value;
      if (roll < 0) return entry.key;
    }
    return pool.last.key;
  }

  T _pick<T>(List<T> list) => list[random.nextInt(list.length)];
}
