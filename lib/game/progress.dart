// What the player keeps between stages (§9, §10).
import 'dart:math';

import 'data.dart';
import 'models.dart';

const startingGold = 30;
const xpPerLevel = 100;
const obstacleGold = 5;
const obstacleXp = 10;

class Progress {
  Progress({
    this.gold = startingGold,
    this.xp = 0,
    Set<String>? owned,
    Map<Slot, String>? equipped,
    Set<int>? cleared,
    this.theme = 'system',
    this.sound = true,
    this.haptics = true,
    this.guideSeen = false,
    this.savedAt = 0,
  }) : owned = owned ?? {},
       equipped = equipped ?? {},
       cleared = cleared ?? {};

  int gold;
  int xp;

  /// When this was last saved (milliseconds since 1970). The newer of the
  /// device copy and the cloud copy wins.
  int savedAt;
  final Set<String> owned;
  final Map<Slot, String> equipped;
  final Set<int> cleared;

  /// «system», «light» or «dark».
  String theme;
  bool sound;
  bool haptics;

  /// The first «Тоглох» shows how to play; once seen, it goes straight on.
  bool guideSeen;

  int get level => 1 + xp ~/ xpPerLevel;

  int get xpIntoLevel => xp % xpPerLevel;

  HeroStats get stats {
    final worn = equipped.values.map(itemById).toList();
    int sum(int Function(Item) of) => worn.fold(0, (s, i) => s + of(i));
    return HeroStats(
      maxHp: 100 + (level - 1) * 10,
      strength: 1 + (level - 1) + sum((i) => i.strength),
      defense: 1 + sum((i) => i.defense),
      luck: 1 + sum((i) => i.luck),
    );
  }

  /// The first stage of each book is open; the others follow in order.
  bool isUnlocked(Stage stage) =>
      stage.id == stagesOf(stage.book).first.id ||
      cleared.contains(stage.id - 1);

  bool canBuy(Item item) => !owned.contains(item.id) && gold >= item.price;

  bool buy(Item item) {
    if (!canBuy(item)) return false;
    gold -= item.price;
    owned.add(item.id);
    equipped[item.slot] = item.id;
    return true;
  }

  void equip(Item item) {
    if (owned.contains(item.id)) equipped[item.slot] = item.id;
  }

  void unequip(Slot slot) => equipped.remove(slot);

  Map<String, Object> toJson() => {
    'gold': gold,
    'xp': xp,
    'owned': owned.toList(),
    'equipped': {for (final e in equipped.entries) e.key.name: e.value},
    'cleared': cleared.toList(),
    'theme': theme,
    'sound': sound,
    'haptics': haptics,
    'guideSeen': guideSeen,
    'savedAt': savedAt,
  };

  /// Restores a save, skipping anything this version no longer knows.
  factory Progress.fromJson(Map<String, dynamic> json) {
    final known = {for (final item in items) item.id: item};
    final owned = <String>{
      for (final id in (json['owned'] as List? ?? const []))
        if (known.containsKey(id)) id as String,
    };
    final equipped = <Slot, String>{};
    (json['equipped'] as Map? ?? const {}).forEach((_, id) {
      if (owned.contains(id)) equipped[known[id]!.slot] = id as String;
    });
    final xp = max(0, json['xp'] as int? ?? 0);
    final cleared = {
      ...(json['cleared'] as List? ?? const []).whereType<int>(),
    };
    return Progress(
      gold: max(0, json['gold'] as int? ?? startingGold),
      xp: xp,
      owned: owned,
      equipped: equipped,
      cleared: cleared,
      theme: json['theme'] as String? ?? 'system',
      sound: json['sound'] as bool? ?? true,
      haptics: json['haptics'] as bool? ?? true,
      // A save from before the guide: someone who has played knows how.
      guideSeen: json['guideSeen'] as bool? ?? (xp > 0 || cleared.isNotEmpty),
      savedAt: max(0, json['savedAt'] as int? ?? 0),
    );
  }
}

class StageReward {
  const StageReward({
    required this.gold,
    required this.xp,
    required this.item,
    required this.levelledUp,
  });

  final int gold;
  final int xp;
  final Item? item;
  final bool levelledUp;
}

/// One attempt at a stage. Nothing reaches [Progress] until [complete], so a
/// defeat leaves gold and experience as they were.
class StageRun {
  StageRun(this.stage, this.progress)
    : stats = progress.stats,
      gold = progress.gold,
      heroHp = progress.stats.maxHp;

  final Stage stage;
  final Progress progress;
  final HeroStats stats;

  /// Gold in hand, including what was earned and spent during this attempt.
  int gold;
  int heroHp;
  int earnedGold = 0;
  int earnedXp = 0;
  int stepIndex = 0;

  StageStep get step => stage.steps[stepIndex];
  bool get finished => stepIndex >= stage.steps.length;

  void completeObstacle() {
    assert(step is ObstacleStep);
    gold += obstacleGold;
    earnedGold += obstacleGold;
    earnedXp += obstacleXp;
    stepIndex++;
  }

  /// Pays for something inside the stage; false if the purse is too small.
  bool spendGold(int amount) {
    if (amount > gold) return false;
    gold -= amount;
    return true;
  }

  /// [goldLeft] is the battle's purse, [bonusGold] what was earned inside it.
  void completeBattle({
    required int heroHp,
    required int goldLeft,
    int bonusGold = 0,
  }) {
    final enemy = (step as BattleStep).enemy;
    final prize = enemy.isBoss ? 50 : 20;
    this.heroHp = heroHp;
    gold = goldLeft + prize;
    earnedGold += prize + bonusGold;
    earnedXp += enemy.isBoss ? 100 : 40;
    stepIndex++;
  }

  /// Commits a won stage and returns what to show the player.
  StageReward complete() {
    assert(finished);
    final before = progress.level;
    final id = stage.rewardItemId;
    Item? item;
    if (id != null && !progress.owned.contains(id)) {
      item = itemById(id);
      progress.owned.add(id);
      progress.equipped.putIfAbsent(item.slot, () => id);
    }
    progress
      ..gold = gold
      ..xp += earnedXp
      ..cleared.add(stage.id);
    return StageReward(
      gold: earnedGold,
      xp: earnedXp,
      item: item,
      levelledUp: progress.level > before,
    );
  }
}
