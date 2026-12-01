// The turn based duel (§6).
import 'dart:math';

import 'board.dart';
import 'damage.dart';
import 'dictionary.dart';
import 'models.dart';

const shuffleCost = 15;
const swapCost = 5;
const longWordLength = 6;
const longWordGold = 5;
const burnDamage = 10;
const burnTurns = 2;
const poisonDamage = 8;
const poisonTurns = 3;
const _freezeBlock = 4; // this turn and the three after it
const cursedTiles = 2;
const hintsPerBattle = 3;

enum IntentKind { attack, guard, charge, heavy, curse }

class Intent {
  const Intent(this.kind, this.value);
  final IntentKind kind;

  /// Damage for attacks, shield points for guarding, 0 while charging.
  final int value;

  String get label => switch (kind) {
    IntentKind.attack => 'Цохилт $value',
    IntentKind.guard => 'Хамгаалалт $value',
    IntentKind.charge => 'Хүч цэнэглэнэ',
    IntentKind.heavy => 'Хүчтэй цохилт $value',
    IntentKind.curse => 'Цохилт $value + хараал',
  };
}

enum BattleOutcome { ongoing, victory, defeat }

/// What happened during one player action, for messages and animation.
class TurnReport {
  TurnReport();
  TurnReport.rejected(this.error);

  String? error;
  WordPower? power;
  int dealt = 0;
  int taken = 0;
  bool reshuffled = false;

  /// The word a hint points at.
  String? hinted;
  final List<String> messages = [];

  bool get accepted => error == null;
}

/// Why [word] cannot be played, or null when it can.
String? wordError(String word, GameDictionary dictionary, WordRule rule) {
  if (word.length < minWordLength) {
    return 'Үг дор хаяж $minWordLength үсэгтэй байна';
  }
  if (!dictionary.contains(word)) return '«$word» толь бичигт алга';
  if (!rule.allows(word)) return rule.description;
  return null;
}

class Battle {
  Battle({
    required this.enemy,
    required this.stats,
    required this.dealer,
    int? heroHp,
    this.gold = 0,
    Random? random,
  }) : random = random ?? Random(),
       heroHp = heroHp ?? stats.maxHp,
       enemyHp = enemy.maxHp {
    board = dealer.deal(rule: enemy.rule, luck: stats.luck);
    intent = _planIntent();
  }

  final Enemy enemy;
  final HeroStats stats;
  final BoardDealer dealer;
  final Random random;

  int heroHp;
  int heroShield = 0;
  int enemyHp;
  int enemyShield = 0;
  int gold;
  int burn = 0;
  int poison = 0;
  int freezeBlock = 0;
  bool frozen = false;
  bool swapUsed = false;
  bool longWordRewarded = false;
  int turn = 1;
  BattleOutcome outcome = BattleOutcome.ongoing;
  late List<Tile> board;
  late Intent intent;
  final Set<String> usedWords = {};

  /// Board positions that cannot be used during this turn.
  final Set<int> cursed = {};
  int hintsLeft = hintsPerBattle;

  bool _charged = false;
  IntentKind? _lastKind;

  bool get isOver => outcome != BattleOutcome.ongoing;

  String wordAt(List<int> picks) => picks.map((i) => board[i].letter).join();

  /// The effect the selected tiles would have, or null if they are not a
  /// playable word yet.
  WordPower? preview(List<int> picks) {
    if (picks.any(cursed.contains)) return null;
    final word = wordAt(picks);
    if (wordError(word, dealer.dictionary, enemy.rule) != null) return null;
    return wordPower(
      word,
      stats: stats,
      enemy: enemy,
      goldenTiles: picks.where((i) => board[i].golden).length,
      repeated: usedWords.contains(word),
    );
  }

  /// Plays the word spelled by the board positions in [picks]. A rejected word
  /// costs nothing.
  TurnReport submit(List<int> picks) {
    if (isOver) return TurnReport.rejected('Тулаан дууссан');
    if (picks.toSet().length != picks.length ||
        picks.any((i) => i < 0 || i >= board.length)) {
      return TurnReport.rejected('Нэг үсгийг нэг л удаа ашиглана');
    }
    if (picks.any(cursed.contains)) {
      return TurnReport.rejected('Хараагдсан үсгийг энэ ээлжинд ашиглахгүй');
    }
    final word = wordAt(picks);
    final error = wordError(word, dealer.dictionary, enemy.rule);
    if (error != null) return TurnReport.rejected(error);

    final power = preview(picks)!;
    final report = TurnReport()..power = power;

    final healed = min(power.heal, stats.maxHp - heroHp);
    heroHp += healed;
    heroShield += power.shield;

    var damage = power.damage;
    if (power.effect != Effect.weapon) {
      final blocked = min(enemyShield, damage);
      enemyShield -= blocked;
      damage -= blocked;
    }
    damage = min(damage, enemyHp);
    enemyHp -= damage;
    report.dealt = damage;

    report.messages.add('$word — $damage гэмтэл');
    if (power.weakHit) report.messages.add('Сул талд туслаа!');
    if (power.resisted) report.messages.add('Дайсан тэсвэртэй байна');
    if (power.repeated) report.messages.add('Давтсан үг тэн хагас хүчтэй');
    if (healed > 0) report.messages.add('+$healed амь');
    if (power.shield > 0) report.messages.add('+${power.shield} бамбай');
    _applyStatus(power, report);

    usedWords.add(word);
    if (!longWordRewarded && word.length >= longWordLength) {
      longWordRewarded = true;
      gold += longWordGold;
      report.messages.add('Урт үг: +$longWordGold зоос');
    }

    final refill = dealer.refill(
      board,
      picks.toSet(),
      rule: enemy.rule,
      luck: stats.luck,
    );
    board = refill.tiles;
    _noteReshuffle(refill, report);

    if (!_checkVictory()) _finishTurn(report);
    return report;
  }

  int get shufflePrice => gold >= shuffleCost ? shuffleCost : 0;

  /// New letters for the whole board; the enemy gets its turn.
  TurnReport shuffle() {
    if (isOver) return TurnReport.rejected('Тулаан дууссан');
    final report = TurnReport();
    final price = shufflePrice;
    gold -= price;
    board = dealer.deal(rule: enemy.rule, luck: stats.luck);
    report.messages.add(
      price > 0 ? 'Тавцан холилоо (−$price зоос)' : 'Тавцан үнэгүй холилоо',
    );
    _finishTurn(report);
    return report;
  }

  bool get canSwap => !isOver && !swapUsed && gold >= swapCost;

  /// Replaces one tile. Costs gold but not the turn.
  TurnReport swap(int index) {
    if (isOver) return TurnReport.rejected('Тулаан дууссан');
    if (swapUsed) return TurnReport.rejected('Ээлжид нэг л удаа солино');
    if (gold < swapCost) return TurnReport.rejected('Зоос хүрэлцэхгүй байна');
    gold -= swapCost;
    swapUsed = true;
    final refill = dealer.swap(
      board,
      index,
      rule: enemy.rule,
      luck: stats.luck,
      blocked: cursed,
    );
    cursed.remove(index);
    if (refill.reshuffled) cursed.clear();
    board = refill.tiles;
    final report = TurnReport()..messages.add('Үсэг солилоо (−$swapCost зоос)');
    _noteReshuffle(refill, report);
    return report;
  }

  /// Shows the first letter and the length of a word that can be played now.
  /// Costs neither gold nor the turn.
  TurnReport hint() {
    if (isOver) return TurnReport.rejected('Тулаан дууссан');
    if (hintsLeft <= 0) return TurnReport.rejected('Санамж дууссан');
    final words = dealer
        .playableWords(board, enemy.rule, blocked: cursed)
        .where((w) => !usedWords.contains(w))
        .toList();
    if (words.isEmpty) {
      return TurnReport.rejected('Санамж олдсонгүй. Тавцангаа холино уу');
    }
    hintsLeft--;
    final word = words[random.nextInt(words.length)];
    return TurnReport()
      ..hinted = word
      ..messages.add(
        'Санамж: ${word[0]}${'·' * (word.length - 1)} (${word.length} үсэг)',
      );
  }

  void _noteReshuffle(Refill refill, TurnReport report) {
    if (!refill.reshuffled) return;
    report.reshuffled = true;
    report.messages.add('Тавцан шинэчлэгдлээ');
  }

  void _applyStatus(WordPower power, TurnReport report) {
    if (power.resisted) return;
    switch (power.effect) {
      case Effect.fire:
        burn = burnTurns;
        report.messages.add('Дайсан түлэгдэж байна');
      case Effect.poison:
        poison = poisonTurns;
        report.messages.add('Дайсан хордлоо');
      case Effect.ice:
        if (freezeBlock == 0) {
          frozen = true;
          freezeBlock = _freezeBlock;
          report.messages.add('Дайсан хөлдлөө');
        } else {
          report.messages.add('Дайсан одоохондоо дахин хөлдөхгүй');
        }
      case Effect.none ||
          Effect.water ||
          Effect.weapon ||
          Effect.heal ||
          Effect.shield:
        break;
    }
  }

  bool _checkVictory() {
    if (enemyHp > 0) return false;
    outcome = BattleOutcome.victory;
    heroShield = 0;
    return true;
  }

  /// Enemy action, end of turn effects and the next intent.
  void _finishTurn(TurnReport report) {
    _enemyAct(report);
    if (heroHp <= 0) {
      outcome = BattleOutcome.defeat;
      heroShield = 0;
      return;
    }
    if (burn > 0) {
      burn--;
      enemyHp = max(0, enemyHp - burnDamage);
      report.messages.add('Түлэгдэлт: $burnDamage');
    }
    if (poison > 0) {
      poison--;
      enemyHp = max(0, enemyHp - poisonDamage);
      report.messages.add('Хор: $poisonDamage');
    }
    if (_checkVictory()) return;
    if (freezeBlock > 0) freezeBlock--;
    swapUsed = false;
    turn++;
    intent = _planIntent();
  }

  void _enemyAct(TurnReport report) {
    enemyShield = 0;
    cursed.clear();
    final wasFrozen = frozen;
    frozen = false;
    _lastKind = intent.kind;
    if (wasFrozen && !enemy.isBoss) {
      _charged = false;
      report.messages.add('${enemy.name} хөлдсөн тул ээлжээ алдлаа');
      return;
    }
    switch (intent.kind) {
      case IntentKind.attack || IntentKind.heavy || IntentKind.curse:
        _charged = false;
        final power = wasFrozen ? intent.value ~/ 2 : intent.value;
        final damage = max(1, power - stats.defense);
        final blocked = min(heroShield, damage);
        heroShield -= blocked;
        final hurt = min(heroHp, damage - blocked);
        heroHp -= hurt;
        report.taken = hurt;
        report.messages.add(
          blocked > 0
              ? '${enemy.name} цохилоо: бамбай $blocked, амь −$hurt'
              : '${enemy.name} цохилоо: амь −$hurt',
        );
        if (intent.kind == IntentKind.curse) _curse(report);
      case IntentKind.guard:
        enemyShield = intent.value;
        report.messages.add('${enemy.name} хамгааллаа');
      case IntentKind.charge:
        _charged = true;
        report.messages.add('${enemy.name} хүчээ цэнэглэв');
    }
  }

  /// Locks two letters, as long as a word can still be made without them.
  void _curse(TurnReport report) {
    for (var attempt = 0; attempt < 20; attempt++) {
      final pair = <int>{};
      final positions = List.generate(board.length, (i) => i)..shuffle(random);
      pair.addAll(positions.take(cursedTiles));
      if (dealer.isPlayable(board, enemy.rule, blocked: pair)) {
        cursed.addAll(pair);
        report.messages.add('$cursedTiles үсэг хараагдлаа');
        return;
      }
    }
  }

  Intent _planIntent() {
    if (_charged) return Intent(IntentKind.heavy, enemy.attack * 2);
    final roll = random.nextInt(100);
    if (roll >= 80) return const Intent(IntentKind.charge, 0);
    if (roll >= 60 && _lastKind != IntentKind.guard) {
      return Intent(IntentKind.guard, enemy.guard);
    }
    if (enemy.curses && roll >= 40 && _lastKind != IntentKind.curse) {
      return Intent(IntentKind.curse, enemy.attack);
    }
    return Intent(IntentKind.attack, enemy.attack);
  }
}
