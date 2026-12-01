import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/damage.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/models.dart';

import 'support.dart';

void main() {
  const stats = HeroStats();

  group('worked examples from the rules (§11)', () {
    test('ДӨЛ against the bear is 98', () {
      final p = wordPower('ДӨЛ', stats: stats, enemy: brownBear);
      expect(p.damage, 98); // 97.5 rounded half up
      expect(p.effect, Effect.fire);
      expect(p.weakHit, isTrue);
    });

    test('МӨРӨН against the bear is 85', () {
      expect(wordPower('МӨРӨН', stats: stats, enemy: brownBear).damage, 85);
    });

    test('ПАЙЗ against the wolf is 60', () {
      expect(wordPower('ПАЙЗ', stats: stats, enemy: wolf).damage, 60);
    });
  });

  test('strength and golden tiles add to the base', () {
    final p = wordPower(
      'НОМ',
      stats: const HeroStats(strength: 3),
      enemy: dummy,
      goldenTiles: 2,
    );
    expect(p.damage, 30 + 15 + 30);
  });

  test('a repeated word is half as strong', () {
    expect(
      wordPower('НОМ', stats: stats, enemy: dummy, repeated: true).damage,
      18,
    ); // 17.5
  });

  test('resistance halves and a plain word never matches', () {
    final p = wordPower('МӨС', stats: stats, enemy: brownBear);
    expect(p.resisted, isTrue);
    expect(p.damage, 25); // (30 + 5 + 15) / 2
    const noResistance = Enemy(
      name: 'x',
      art: 'wolf',
      maxHp: 1,
      attack: 1,
      weakness: Effect.none,
    );
    final plain = wordPower('НОМ', stats: stats, enemy: noResistance);
    expect(plain.weakHit, isFalse);
    expect(plain.resisted, isFalse);
    expect(plain.damage, 35);
  });

  test('only exact words are magic', () {
    expect(effectOf('ГАЛ'), Effect.fire);
    expect(effectOf('ГАЛТ'), Effect.none);
    expect(effectOf('ЭМ'), Effect.none);
  });

  test('healing and shield words', () {
    final heal = wordPower('РАШААН', stats: stats, enemy: dummy);
    expect(heal.heal, 48);
    expect(heal.damage, 26); // (60 + 5) × 0.4
    final guard = wordPower(
      'БАМБАЙ',
      stats: const HeroStats(defense: 3),
      enemy: dummy,
    );
    expect(guard.shield, 60);
    expect(guard.heal, 0);
  });
}
