import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/dictionary.dart';
import 'package:word_game/game/letters.dart';
import 'package:word_game/game/models.dart';
import 'package:word_game/ui/svg_art.dart';

import 'support.dart';

void main() {
  group('letters', () {
    test('Ө, Ю and Ы count as vowels', () {
      expect(vowels, containsAll(['Ө', 'Ю', 'Ы']));
    });

    test('vowel harmony', () {
      for (final w in ['ЖАД', 'НУМ', 'ЯС', 'ЁС', 'РАШААН']) {
        expect(isMasculine(w), isTrue, reason: w);
        expect(isFeminine(w), isFalse, reason: w);
      }
      for (final w in ['СҮХ', 'ЕС', 'МӨС']) {
        expect(isFeminine(w), isTrue, reason: w);
        expect(isMasculine(w), isFalse, reason: w);
      }
      // Only neutral vowels, or a mix: neither.
      for (final w in ['ИЛД', 'ГАЛТЭРЭГ']) {
        expect(isMasculine(w), isFalse, reason: w);
        expect(isFeminine(w), isFalse, reason: w);
      }
    });

    test('a letter cannot be used more often than it is on the board', () {
      final counts = letterCounts('ГАЛ'.split(''));
      expect(canSpell('ГАЛ', counts), isTrue);
      expect(canSpell('ГАЛАА', counts), isFalse);
    });
  });

  test('every stage tells a tale around its obstacles and enemy', () {
    expect(stages.map((s) => s.id), [1, 2, 3, 4, 5]);
    expect(chronicle.map((s) => s.id), [for (var n = 1; n <= 12; n++) 100 + n]);
    expect(chronicle.first.label, '1-р бүлэг');
    expect(chronicle.last.label, '12-р бүлэг');
    expect(stages.first.label, '1-р үлгэр');
    for (final stage in allStages) {
      expect(stage.tale.intro, isNotEmpty);
      expect(stage.tale.outro, isNotEmpty);
      expect(stage.tale.moral, isNotEmpty);
      expect(stage.steps.whereType<ObstacleStep>(), hasLength(4));
      expect(stage.steps.last, isA<BattleStep>());
      for (final step in stage.steps.whereType<ObstacleStep>()) {
        final plain = step.obstacle.parts.map((p) => p.text).join();
        expect(plain, isNot(contains('[')));
        expect(step.obstacle.parts.where((p) => p.marked), hasLength(1));
      }
    }
  });

  test('every chapter links to its source instead of carrying it', () {
    var next = 1;
    for (final stage in chronicle) {
      expect(stage.source, 'https://nuutstovchoo.com/buleg-${stage.number}');
      expect(Uri.parse(stage.video!).host, 'www.youtube.com');
      expect(stage.tale.subtitle, contains('товч өгүүлэл'));
      // The verse ranges follow each other without a gap.
      final range = RegExp(r'§ (\d+)–(\d+)').firstMatch(stage.tale.subtitle)!;
      expect(int.parse(range[1]!), next, reason: stage.label);
      next = int.parse(range[2]!) + 1;
    }
    expect(next, 283);
  });

  test('each marked word appears once in its tale', () {
    for (final stage in allStages) {
      final marks = [
        for (final path in stage.tale.paths)
          for (final m in RegExp(r'\[([^\]]+)\]').allMatches(path)) m[1]!,
      ];
      expect(marks, hasLength(4), reason: stage.name);
      expect(marks.toSet(), hasLength(4), reason: stage.name);
    }
  });

  test('names are unique and every picture exists', () {
    final obstacles = [
      for (final stage in allStages)
        for (final step in stage.steps.whereType<ObstacleStep>()) step.obstacle,
    ];
    final enemies = [
      for (final stage in allStages)
        for (final step in stage.steps.whereType<BattleStep>()) step.enemy,
    ];
    final names = [
      for (final o in obstacles) o.name,
      for (final e in enemies) e.name,
      for (final i in items) i.name,
      for (final stage in allStages) stage.name,
    ];
    final seen = <String>{};
    expect(names.where((n) => !seen.add(n)), isEmpty);
    for (final art in [
      for (final o in obstacles) o.art,
      for (final e in enemies) e.art,
    ]) {
      expect(artNames, contains(art));
    }
    for (final stage in chronicle) {
      final id = stage.rewardItemId;
      if (id != null) expect(() => itemById(id), returnsNormally);
    }
  });

  group('dictionary', () {
    test('loads the whole list in upper case', () {
      expect(realDictionary.length, greaterThan(60000));
      expect(realDictionary.contains('МӨРӨН'), isTrue);
      expect(realDictionary.contains('мөрөн'), isFalse);
    });

    test('rejects words shorter than three letters', () {
      final d = GameDictionary(words: ['эм', 'ус', 'гал'], common: ['ус']);
      expect(d.contains('ЭМ'), isFalse);
      expect(d.contains('УС'), isFalse);
      expect(d.contains('ГАЛ'), isTrue);
    });

    test('knows every spell word', () {
      for (final word in spellWords.values.expand((w) => w)) {
        expect(realDictionary.contains(word), isTrue, reason: word);
      }
    });

    test('knows every obstacle solution and it fits the board', () {
      for (final stage in allStages) {
        for (final step in stage.steps.whereType<ObstacleStep>()) {
          for (final word in step.obstacle.solutions) {
            expect(realDictionary.contains(word), isTrue, reason: word);
            expect(word.length, inInclusiveRange(3, 10), reason: word);
            final marked = step.obstacle.parts.where((p) => p.marked);
            expect(
              marked.map((p) => p.text.toUpperCase()),
              contains(word),
              reason: 'the sentence must show «$word»',
            );
          }
        }
      }
    });

    test('every common word is accepted', () {
      expect(realDictionary.common.length, greaterThan(300));
      expect(realDictionary.common.every(realDictionary.contains), isTrue);
    });

    test('every boss rule leaves seed words and a usable weakness', () {
      for (final stage in allStages) {
        for (final step in stage.steps.whereType<BattleStep>()) {
          final enemy = step.enemy;
          expect(
            realDictionary.common
                .where((w) => w.length <= 6 && enemy.rule.allows(w))
                .length,
            greaterThan(20),
            reason: enemy.name,
          );
          expect(
            spellWords[enemy.weakness]!.where(enemy.rule.allows),
            isNotEmpty,
            reason: enemy.name,
          );
        }
      }
    });
  });
}
