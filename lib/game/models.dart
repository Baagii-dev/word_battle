import 'letters.dart';
import 'tales.dart';

/// What a «magic word» does (§4.4).
enum Effect {
  none('Энгийн'),
  fire('Гал'),
  ice('Мөс'),
  water('Ус'),
  poison('Хор'),
  weapon('Зэвсэг'),
  heal('Эмчилгээ'),
  shield('Хамгаалалт');

  const Effect(this.label);
  final String label;
}

const spellWords = <Effect, List<String>>{
  Effect.fire: ['ГАЛ', 'ДӨЛ', 'ЦОГ'],
  Effect.ice: ['МӨС', 'ЦАС', 'ХҮЙТЭН'],
  Effect.water: ['БОРОО', 'УРСГАЛ', 'ДАЛАЙ'],
  Effect.poison: ['ХОР'],
  Effect.weapon: ['СҮХ', 'ЖАД', 'ИЛД', 'НУМ'],
  Effect.heal: ['ЭМЧ', 'РАШААН', 'ЭДГЭЭХ', 'ЭМЧЛЭХ'],
  Effect.shield: ['БАМБАЙ', 'ХУЯГ', 'ХААЛТ'],
};

/// Only the exact word has an effect: ГАЛТ is not ГАЛ.
Effect effectOf(String word) {
  for (final entry in spellWords.entries) {
    if (entry.value.contains(word)) return entry.key;
  }
  return Effect.none;
}

/// Extra requirement a boss puts on every word.
enum WordRule {
  any(''),
  atLeastFive('5 ба түүнээс дээш үсэгтэй үгээр цохино'),
  masculine('Зөвхөн эр үгээр цохино (А, О, У...)');

  const WordRule(this.description);
  final String description;

  bool allows(String word) => switch (this) {
    WordRule.any => true,
    WordRule.atLeastFive => word.length >= 5,
    WordRule.masculine => isMasculine(word),
  };
}

class Enemy {
  const Enemy({
    required this.name,
    required this.art,
    required this.maxHp,
    required this.attack,
    required this.weakness,
    this.resistance = Effect.none,
    this.rule = WordRule.any,
    this.isBoss = false,
    this.curses = false,
    this.greeting = '',
  });

  final String name;
  final String art;
  final int maxHp;
  final int attack;
  final Effect weakness;
  final Effect resistance;
  final WordRule rule;
  final bool isBoss;

  /// Whether it can lock letters (§6.4).
  final bool curses;

  /// What it says when the battle starts.
  final String greeting;

  int get guard => isBoss ? 30 : 20;
}

/// A piece of a sentence; [word] is set for the words that clear obstacles.
typedef TextPart = ({String text, bool marked});

class Obstacle {
  const Obstacle({
    required this.name,
    required this.art,
    required this.text,
    required this.solutions,
  });

  final String name;
  final String art;

  /// The tale's sentence, with the clearing words in [brackets].
  final String text;
  final List<String> solutions;

  /// [text] split at the brackets, marking only this obstacle's words.
  List<TextPart> get parts {
    final result = <TextPart>[];
    var last = 0;
    for (final match in RegExp(r'\[([^\]]+)\]').allMatches(text)) {
      if (match.start > last) {
        result.add((text: text.substring(last, match.start), marked: false));
      }
      final word = match[1]!;
      result.add((text: word, marked: solutions.contains(word.toUpperCase())));
      last = match.end;
    }
    if (last < text.length) {
      result.add((text: text.substring(last), marked: false));
    }
    return result;
  }
}

/// Where a tale takes place; chooses the background drawing.
enum Scene { steppe, desert, winter, mountain, cave }

sealed class StageStep {
  const StageStep();
}

class ObstacleStep extends StageStep {
  const ObstacleStep(this.obstacle);
  final Obstacle obstacle;
}

class BattleStep extends StageStep {
  const BattleStep(this.enemy);
  final Enemy enemy;
}

/// The two books the map can show.
enum Book {
  tales('Үлгэр', 'үлгэр'),
  chronicle('Нууц товчоо', 'бүлэг');

  const Book(this.title, this.unit);
  final String title;

  /// What one stage of this book is called.
  final String unit;
}

class Stage {
  const Stage({
    required this.id,
    required this.tale,
    required this.scene,
    required this.steps,
    this.rewardItemId,
    this.book = Book.tales,
    this.source,
    this.video,
    this.videoNote,
  });

  /// Unique across the books: tales from 1, chronicle chapters from 101.
  final int id;
  final Book book;

  /// Where the full text can be read, if the stage retells one.
  final String? source;

  /// A talk that explains the stage's story.
  final String? video;

  /// Which part of the series the [video] starts.
  final String? videoNote;

  /// The stage's place in its own book, starting at 1.
  int get number => id % 100;
  final Tale tale;
  final Scene scene;
  final List<StageStep> steps;
  final String? rewardItemId;

  String get name => tale.title;

  /// «1-р үлгэр», «1-р бүлэг».
  String get label => '$number-р ${book.unit}';
}

class HeroStats {
  const HeroStats({
    this.maxHp = 100,
    this.strength = 1,
    this.defense = 1,
    this.luck = 1,
  });

  final int maxHp;
  final int strength;
  final int defense;
  final int luck;
}

enum Slot {
  weapon('Зэвсэг'),
  helmet('Дуулга'),
  armor('Хуяг'),
  boots('Гутал'),
  charm('Сахиус');

  const Slot(this.label);
  final String label;
}

class Item {
  const Item({
    required this.id,
    required this.name,
    required this.slot,
    required this.price,
    required this.art,
    this.strength = 0,
    this.defense = 0,
    this.luck = 0,
    this.premium = false,
  });

  final String id;
  final String name;
  final Slot slot;
  final int price;
  final String art;
  final int strength;
  final int defense;
  final int luck;

  /// The strongest gear: costs a lot, is never a stage reward, and only
  /// players who are signed in see it in the shop.
  final bool premium;

  String get bonusText => [
    if (strength > 0) 'Хүч +$strength',
    if (defense > 0) 'Хамгаалалт +$defense',
    if (luck > 0) 'Аз +$luck',
  ].join(' · ');
}
