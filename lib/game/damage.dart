// Word power (§6.2). Integer arithmetic keeps 97.5 from becoming 97.4999.
import 'letters.dart';
import 'models.dart';

class WordPower {
  const WordPower({
    required this.effect,
    required this.damage,
    required this.heal,
    required this.shield,
    required this.weakHit,
    required this.resisted,
    required this.repeated,
  });

  final Effect effect;
  final int damage;
  final int heal;
  final int shield;
  final bool weakHit;
  final bool resisted;
  final bool repeated;
}

WordPower wordPower(
  String word, {
  required HeroStats stats,
  required Enemy enemy,
  int goldenTiles = 0,
  bool repeated = false,
}) {
  final effect = effectOf(word);
  final base =
      word.length * 10 +
      stats.strength * 5 +
      countRare(word) * 15 +
      goldenTiles * 15;
  final weak = effect != Effect.none && enemy.weakness == effect;
  final resisted = effect != Effect.none && enemy.resistance == effect;

  var numerator = base;
  var denominator = 1;
  void scale(int n, int d) {
    numerator *= n;
    denominator *= d;
  }

  if (effect == Effect.fire) scale(13, 10);
  if (effect == Effect.heal || effect == Effect.shield) scale(4, 10);
  if (weak) scale(3, 2);
  if (resisted) scale(1, 2);
  if (repeated) scale(1, 2);

  return WordPower(
    effect: effect,
    // Round half up, once.
    damage: (2 * numerator + denominator) ~/ (2 * denominator),
    heal: effect == Effect.heal ? word.length * 8 : 0,
    shield: effect == Effect.shield ? word.length * 8 + stats.defense * 4 : 0,
    weakHit: weak,
    resisted: resisted,
    repeated: repeated,
  );
}
