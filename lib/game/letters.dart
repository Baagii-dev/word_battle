// Mongolian Cyrillic letter rules (docs/togloomiin_durem.md §4.3, §8).

const vowels = {'А', 'Э', 'И', 'О', 'У', 'Ө', 'Ү', 'Е', 'Ё', 'Ю', 'Я', 'Ы'};

/// Letters that add [rareBonus] damage each.
const rareLetters = {'Ө', 'Ү', 'Ё', 'Щ', 'Ъ', 'Ь', 'Ж', 'З'};

const _backVowels = {'А', 'О', 'У', 'Я', 'Ё', 'Ы'};
const _frontVowels = {'Э', 'Ө', 'Ү', 'Е'};

int countRare(String word) => word.split('').where(rareLetters.contains).length;

/// «Эр үг»: has a back vowel and no front vowel. И and Ю are neutral.
bool isMasculine(String word) {
  final letters = word.split('');
  return letters.any(_backVowels.contains) &&
      !letters.any(_frontVowels.contains);
}

/// «Эм үг»: has a front vowel and no back vowel.
bool isFeminine(String word) {
  final letters = word.split('');
  return letters.any(_frontVowels.contains) &&
      !letters.any(_backVowels.contains);
}

Map<String, int> letterCounts(Iterable<String> letters) {
  final counts = <String, int>{};
  for (final letter in letters) {
    counts[letter] = (counts[letter] ?? 0) + 1;
  }
  return counts;
}

/// Whether [word] can be spelled using each of [counts] at most once.
bool canSpell(String word, Map<String, int> counts) {
  final used = <String, int>{};
  for (var i = 0; i < word.length; i++) {
    final letter = word[i];
    final next = (used[letter] ?? 0) + 1;
    if (next > (counts[letter] ?? 0)) return false;
    used[letter] = next;
  }
  return true;
}
