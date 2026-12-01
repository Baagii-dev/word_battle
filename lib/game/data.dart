// Game content (§3, §7, §8, §9). Add stages, enemies and items here.
import 'chronicle.dart';
import 'models.dart';
import 'tales.dart';

const wolf = Enemy(
  name: 'Мангасын чоно',
  art: 'wolf',
  maxHp: 140,
  attack: 15,
  weakness: Effect.fire,
  greeting: 'Эзэн минь энэ үлгэрийг будлиулахыг тушаасан юм!',
);

const seventhSun = Enemy(
  name: 'Долоо дахь нар',
  art: 'sun',
  maxHp: 215,
  attack: 21,
  weakness: Effect.water,
  resistance: Effect.fire,
  greeting: 'Миний халууныг үгээрээ дарж чадах уу?',
);

const brownBear = Enemy(
  name: 'Хүрэн баавгай',
  art: 'bear',
  maxHp: 270,
  attack: 24,
  weakness: Effect.fire,
  resistance: Effect.ice,
  greeting: 'Хэн миний өвлийн нойрыг үймүүлэв ээ?!',
);

const blackMangas = Enemy(
  name: 'Атгаа хар мангас',
  art: 'mangas',
  maxHp: 360,
  attack: 23,
  weakness: Effect.weapon,
  resistance: Effect.poison,
  rule: WordRule.masculine,
  isBoss: true,
  curses: true,
  greeting: 'Арван таван толгойн минь аль нь ч чиний үгнээс айхгүй!',
);

const lobsogoldoi = Enemy(
  name: 'Лобсоголдой',
  art: 'lobsogoldoi',
  maxHp: 500,
  attack: 28,
  weakness: Effect.water,
  resistance: Effect.fire,
  rule: WordRule.atLeastFive,
  isBoss: true,
  curses: true,
  greeting: 'Арван хоёр толгойтой надад хэн ч ялж чадахгүй!',
);

const hardWinter = Enemy(
  name: 'Хатуу өвөл',
  art: 'blizzard',
  maxHp: 180,
  attack: 17,
  weakness: Effect.fire,
  resistance: Effect.ice,
  greeting: 'Өнчирсөн гэрийг би сорино!',
);

const loneliness = Enemy(
  name: 'Ганцаардал',
  art: 'trial_lonely',
  maxHp: 255,
  attack: 21,
  weakness: Effect.fire,
  greeting: 'Хамт байх хүнгүй чи хэр удаан тэсэх вэ?',
);

const darkNight = Enemy(
  name: 'Харанхуй шөнө',
  art: 'trial_night',
  maxHp: 290,
  attack: 28,
  weakness: Effect.fire,
  resistance: Effect.ice,
  greeting: 'Миний харанхуйд зам олж чадах уу?',
);

const discord = Enemy(
  name: 'Эв эвдрэл',
  art: 'trial_discord',
  maxHp: 400,
  attack: 23,
  weakness: Effect.water,
  resistance: Effect.poison,
  isBoss: true,
  curses: true,
  greeting: 'Би нөхдийг хооронд нь хагалдаг!',
);

const slander = Enemy(
  name: 'Хов жив',
  art: 'trial_gossip',
  maxHp: 350,
  attack: 32,
  weakness: Effect.ice,
  curses: true,
  greeting: 'Миний шивнээнд итгэхгүй байж чадах уу?',
);

const betrayal = Enemy(
  name: 'Урвалт',
  art: 'trial_betrayal',
  maxHp: 375,
  attack: 36,
  weakness: Effect.weapon,
  resistance: Effect.ice,
  greeting: 'Хэнд ч бүү итгэ!',
);

const pride = Enemy(
  name: 'Бардам зан',
  art: 'trial_pride',
  maxHp: 390,
  attack: 39,
  weakness: Effect.ice,
  resistance: Effect.fire,
  greeting: 'Надаас дээр хэн ч үгүй!',
);

const doubt = Enemy(
  name: 'Эргэлзээ',
  art: 'trial_doubt',
  maxHp: 530,
  attack: 33,
  weakness: Effect.weapon,
  resistance: Effect.poison,
  rule: WordRule.masculine,
  isBoss: true,
  greeting: 'Чиний үг үнэхээр бат уу?',
);

const drowsiness = Enemy(
  name: 'Нойрмог сэтгэл',
  art: 'trial_sleep',
  maxHp: 470,
  attack: 43,
  weakness: Effect.water,
  greeting: 'Нүдээ аниад амраач...',
);

const forestMist = Enemy(
  name: 'Ойн манан',
  art: 'trial_mist',
  maxHp: 500,
  attack: 45,
  weakness: Effect.fire,
  resistance: Effect.water,
  greeting: 'Миний дунд мөр бүхэн алга болно.',
);

const farDesert = Enemy(
  name: 'Алсын цөл',
  art: 'trial_desert',
  maxHp: 505,
  attack: 50,
  weakness: Effect.water,
  resistance: Effect.fire,
  greeting: 'Алс замд ус чинь хүрэх үү?',
);

const oblivion = Enemy(
  name: 'Мартагдал',
  art: 'trial_forget',
  maxHp: 765,
  attack: 43,
  weakness: Effect.water,
  resistance: Effect.poison,
  rule: WordRule.atLeastFive,
  isBoss: true,
  curses: true,
  greeting: 'Бичигдээгүй бүхнийг би авч одно!',
);

/// An obstacle of [tale]'s path; [word] is the marked word that clears it.
ObstacleStep _obstacle(Tale tale, String word, String name, String art) {
  final marked = '[${word.toLowerCase()}]';
  return ObstacleStep(
    Obstacle(
      name: name,
      art: art,
      text: tale.paths.firstWhere((p) => p.contains(marked)),
      solutions: [word],
    ),
  );
}

final stages = <Stage>[
  Stage(
    id: 1,
    tale: tale1,
    scene: Scene.steppe,
    steps: [
      _obstacle(tale1, 'АЛХ', 'Өндөр хад', 'rock'),
      _obstacle(tale1, 'ХУТГА', 'Өтгөн шугуй', 'bush'),
      _obstacle(tale1, 'ЗАВЬ', 'Гүн гол', 'boat_river'),
      _obstacle(tale1, 'БАМБАР', 'Харанхуй хавцал', 'darkness'),
      const BattleStep(wolf),
    ],
  ),
  Stage(
    id: 2,
    tale: tale2,
    scene: Scene.desert,
    steps: [
      _obstacle(tale2, 'БУЛАГ', 'Цангаа', 'spring'),
      _obstacle(tale2, 'НӨМРӨГ', 'Элсэн шуурга', 'storm'),
      _obstacle(tale2, 'ГУТАЛ', 'Хорт хилэнц', 'scorpion'),
      _obstacle(tale2, 'ОЛС', 'Хадан хясаа', 'cliff'),
      const BattleStep(seventhSun),
    ],
    rewardItemId: 'axe',
  ),
  Stage(
    id: 3,
    tale: tale3,
    scene: Scene.winter,
    steps: [
      _obstacle(tale3, 'ГАЛ', 'Мөсөн хана', 'ice_wall'),
      _obstacle(tale3, 'СҮХ', 'Унасан мод', 'log'),
      _obstacle(tale3, 'ЛУУВАН', 'Өлссөн туулай', 'rabbit'),
      _obstacle(tale3, 'ЦАНА', 'Гүн цас', 'snowdrift'),
      const BattleStep(brownBear),
    ],
  ),
  Stage(
    id: 4,
    tale: tale4,
    scene: Scene.mountain,
    steps: [
      _obstacle(tale4, 'ДЭЭЛ', 'Хүйтэн салхи', 'wind'),
      _obstacle(tale4, 'ТҮЛХҮҮР', 'Цоожтой хаалга', 'door'),
      _obstacle(tale4, 'НУМ', 'Мангасын бүргэд', 'eagle'),
      _obstacle(tale4, 'ГҮҮР', 'Гүн ангал', 'chasm'),
      const BattleStep(blackMangas),
    ],
    rewardItemId: 'helmet',
  ),
  Stage(
    id: 5,
    tale: tale5,
    scene: Scene.cave,
    steps: [
      _obstacle(tale5, 'ДЭНЛҮҮ', 'Тас харанхуй', 'cave'),
      _obstacle(tale5, 'ИЛД', 'Аалзны тор', 'web'),
      _obstacle(tale5, 'МӨС', 'Галт гол', 'fire_river'),
      _obstacle(tale5, 'ХОР', 'Мангас харуул', 'mangas'),
      const BattleStep(lobsogoldoi),
    ],
    rewardItemId: 'sword',
  ),
];

/// Chapter [number] of the chronicle: its four marked words, then its trial.
Stage _chapter(
  int number,
  Tale tale,
  Scene scene,
  List<(String word, String name, String art)> path,
  Enemy trial, {
  String? rewardItemId,
}) => Stage(
  id: 100 + number,
  book: Book.chronicle,
  tale: tale,
  source: chapterSource(number),
  video: number == 1 ? chapter1Video : chronicleSeries,
  scene: scene,
  steps: [
    for (final (word, name, art) in path) _obstacle(tale, word, name, art),
    BattleStep(trial),
  ],
  rewardItemId: rewardItemId,
);

/// «Монголын нууц товчоо», one stage per chapter.
final chronicle = <Stage>[
  _chapter(
    1,
    chapter1,
    Scene.steppe,
    [
      ('СУМ', 'Эвийн сургаал', 'arrows'),
      ('УРХИ', 'Бодончарын ан', 'snare'),
      ('ШАГАЙ', 'Дэлүүн болдог', 'knucklebone'),
      ('ШОНХОР', 'Дэй сэцэний зүүд', 'falcon'),
    ],
    hardWinter,
    rewardItemId: 'bow',
  ),
  _chapter(
    2,
    chapter2,
    Scene.steppe,
    [
      ('МАНГИР', 'Өлсгөлөн хавар', 'onion'),
      ('ДӨНГӨ', 'Олзны шөнө', 'yoke'),
      ('МОРЬ', 'Алдсан адуу', 'horse'),
      ('ТЭРЭГ', 'Мэргидийн довтолгоо', 'cart'),
    ],
    loneliness,
    rewardItemId: 'deel',
  ),
  _chapter(3, chapter3, Scene.mountain, [
    ('ХЭНГЭРЭГ', 'Андын хариу', 'drum'),
    ('САЛ', 'Хилго мөрөн', 'raft'),
    ('БҮС', 'Андын барилдлага', 'belt'),
    ('ҮНЭЭ', 'Хорчийн ёр', 'cow'),
  ], darkNight),
  _chapter(
    4,
    chapter4,
    Scene.steppe,
    [
      ('БӨХ', 'Хурмын хэрүүл', 'wrestlers'),
      ('ЭЭМЭГ', 'Өнчин хөвүүн', 'earring'),
      ('ШУУРГА', 'Хүйтний тэнгэр', 'storm'),
      ('ЗЭВ', 'Шударга харваач', 'arrows'),
    ],
    discord,
    rewardItemId: 'cap',
  ),
  _chapter(5, chapter5, Scene.winter, [
    ('ОЛЗ', 'Татаарын аян', 'sack'),
    ('ТҮҮДЭГ', 'Орхисон буудал', 'campfire'),
    ('ХУРИМ', 'Нууц урилга', 'cup'),
    ('СҮҮ', 'Малчны сэрэмж', 'bucket'),
  ], slander),
  _chapter(
    6,
    chapter6,
    Scene.desert,
    [
      ('ТООС', 'Алсын мэдээ', 'wind'),
      ('ЭМЭЭЛ', 'Хоцорсон нөхөд', 'saddle'),
      ('НУУР', 'Балжунгийн эрэг', 'spring'),
      ('АСАР', 'Ван ханы найр', 'tent'),
    ],
    betrayal,
    rewardItemId: 'boots',
  ),
  _chapter(7, chapter7, Scene.mountain, [
    ('ХУНДАГА', 'Гүрбэсүгийн тахил', 'cup'),
    ('ХУУР', 'Уянгат орой', 'fiddle'),
    ('ТУГ', 'Тугийн тахилга', 'banner'),
    ('ХАРУУЛ', 'Саарь хээр', 'shield'),
  ], pride),
  _chapter(
    8,
    chapter8,
    Scene.steppe,
    [
      ('УГАЛЗ', 'Танну уул', 'ram'),
      ('ХӨНЖИЛ', 'Бага насны дурсамж', 'blanket'),
      ('ЦАГААН', 'Их хуралдай', 'banner'),
      ('МОД', 'Хорхунагийн сүүдэр', 'tree'),
    ],
    doubt,
    rewardItemId: 'amulet',
  ),
  _chapter(9, chapter9, Scene.mountain, [
    ('ӨЛГИЙ', 'Булган бэлэг', 'cradle'),
    ('ХОНЬ', 'Дэгэйн сүрэг', 'sheep'),
    ('АРАВ', 'Аравтын ёс', 'arrows'),
    ('ЭЭЛЖ', 'Өдрийн торгууд', 'shield'),
  ], drowsiness),
  _chapter(
    10,
    chapter10,
    Scene.winter,
    [
      ('ҮҮЛ', 'Үүлэрхэг шөнө', 'cloud'),
      ('ХУЯГ', 'Зэвсгийн сан', 'armor'),
      ('МӨС', 'Идүүдийн элч', 'ice_wall'),
      ('БУЛГА', 'Ойн бэлэг', 'sable'),
    ],
    forestMist,
    rewardItemId: 'mail',
  ),
  _chapter(
    11,
    chapter11,
    Scene.desert,
    [
      ('ДАВАА', 'Үнэгэн хөтөл', 'cliff'),
      ('ХААЛГА', 'Цавчаал боомт', 'door'),
      ('ЭЛЧ', 'Элчийн хэрэг', 'scroll'),
      ('МӨРӨН', 'Умардын аян', 'boat_river'),
    ],
    farDesert,
    rewardItemId: 'snuff',
  ),
  _chapter(12, chapter12, Scene.steppe, [
    ('ХУЛАН', 'Тангудын зам', 'wild_ass'),
    ('ӨРТӨӨ', 'Тал нутгийн зам', 'ger'),
    ('ХУДАГ', 'Усгүй говь', 'well'),
    ('НОМ', 'Хөдөө арал', 'book'),
  ], oblivion),
];

/// Every stage of every book.
List<Stage> get allStages => [...stages, ...chronicle];

/// The stages of one book, in order.
List<Stage> stagesOf(Book book) => switch (book) {
  Book.tales => stages,
  Book.chronicle => chronicle,
};

const items = <Item>[
  Item(
    id: 'axe',
    name: 'Сүх',
    slot: Slot.weapon,
    price: 30,
    art: 'gear_axe',
    strength: 1,
  ),
  Item(
    id: 'bow',
    name: 'Нум',
    slot: Slot.weapon,
    price: 60,
    art: 'gear_bow',
    strength: 2,
  ),
  Item(
    id: 'sword',
    name: 'Илд',
    slot: Slot.weapon,
    price: 120,
    art: 'gear_sword',
    strength: 3,
  ),
  Item(
    id: 'cap',
    name: 'Арьсан малгай',
    slot: Slot.helmet,
    price: 25,
    art: 'gear_cap',
    defense: 1,
  ),
  Item(
    id: 'helmet',
    name: 'Төмөр дуулга',
    slot: Slot.helmet,
    price: 55,
    art: 'gear_helmet',
    defense: 2,
  ),
  Item(
    id: 'deel',
    name: 'Дээл',
    slot: Slot.armor,
    price: 25,
    art: 'gear_deel',
    defense: 1,
  ),
  Item(
    id: 'mail',
    name: 'Хөө хуяг',
    slot: Slot.armor,
    price: 80,
    art: 'gear_mail',
    defense: 3,
  ),
  Item(
    id: 'boots',
    name: 'Монгол гутал',
    slot: Slot.boots,
    price: 35,
    art: 'gear_boots',
    luck: 2,
  ),
  Item(
    id: 'amulet',
    name: 'Сахиус',
    slot: Slot.charm,
    price: 40,
    art: 'gear_charm',
    luck: 1,
    defense: 1,
  ),
  Item(
    id: 'snuff',
    name: 'Хөөрөг',
    slot: Slot.charm,
    price: 50,
    art: 'gear_charm',
    luck: 3,
  ),
];

Item itemById(String id) => items.firstWhere((item) => item.id == id);
