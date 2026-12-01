import 'letters.dart';

const minWordLength = 3;

/// The accepted words plus the small list of well known words that boards are
/// built from.
class GameDictionary {
  GameDictionary({
    required Iterable<String> words,
    required Iterable<String> common,
  }) : this._(_normalise(words), _normalise(common).toList());

  GameDictionary._(Set<String> words, this.common)
    : _words = words..addAll(common),
      letterWeights = _weigh(words);

  /// Parses the asset files: one or more words per line, `#` starts a comment.
  factory GameDictionary.parse(String words, String common) =>
      GameDictionary(words: _tokens(words), common: _tokens(common));

  final Set<String> _words;
  final List<String> common;

  /// How often each letter occurs in the dictionary; used to deal new tiles.
  final Map<String, int> letterWeights;

  int get length => _words.length;

  bool contains(String word) => _words.contains(word);

  static Iterable<String> _tokens(String text) sync* {
    for (final line in text.split('\n')) {
      if (line.startsWith('#')) continue;
      for (final token in line.split(' ')) {
        if (token.trim().isNotEmpty) yield token.trim();
      }
    }
  }

  static Set<String> _normalise(Iterable<String> words) => {
    for (final word in words)
      if (word.length >= minWordLength) word.toUpperCase(),
  };

  static Map<String, int> _weigh(Set<String> words) {
    final counts = <String, int>{};
    for (final word in words) {
      letterCounts(word.split('')).forEach((letter, n) {
        counts[letter] = (counts[letter] ?? 0) + n;
      });
    }
    return counts;
  }
}
