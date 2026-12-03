// Figma screen «08 Дүрэм»: short, friendly rules for 8-14 year olds, with
// small pictures of tiles instead of long sentences.
import 'package:flutter/material.dart';

import '../../game/battle.dart';
import '../../game/letters.dart';
import '../../game/models.dart';
import '../../game/obstacle_run.dart';
import '../theme.dart';
import '../widgets.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) => GameScreen(
    header: const ScreenHeader(title: 'Дүрэм'),
    children: [
      Expanded(
        child: ListView(
          children: [
            const _HowToPlay(),
            _Section(
              icon: Icons.spellcheck,
              color: AppColors.blue,
              title: 'Үг бүтээх',
              children: const [
                _Tiles('ХАД'),
                _Line('Үсэг дээр дарж 3 ба түүнээс урт үг бүтээ.'),
                _Line('Нэг үсгийг нэг үгэнд нэг л удаа ашиглана.'),
                _Line('Буруу үг бичвэл зүгээр, дахин оролдоорой!'),
              ],
            ),
            _Section(
              icon: Icons.flash_on,
              color: AppColors.red,
              title: 'Цохилтын хүч',
              children: [
                const Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _Chip('Үсэг бүр +10'),
                    _Chip('Хүч бүр +5'),
                    _Chip('Ховор үсэг +15'),
                    _Chip('Алтан нүд +15'),
                  ],
                ),
                const SizedBox(height: 10),
                const _Example(),
                _Line('Ховор үсэг: ${rareLetters.join(' ')}'),
                const _Line('Мангасын сул талд тохирох шидэт үг ×1.5 хүчтэй.'),
                const _Line('Тэсвэртэй бол ×0.5, давтсан үг тэн хагас хүчтэй.'),
              ],
            ),
            _Section(
              icon: Icons.auto_awesome,
              color: AppColors.cursed,
              title: 'Шидэт үг',
              children: [
                const _Line('Эдгээр үг онцгой хүчтэй:'),
                const SizedBox(height: 6),
                for (final entry in spellWords.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Chip(entry.key.label, color: _effectColor(entry.key)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              entry.value.join(', '),
                              style: textStyle(14, weight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            _Section(
              icon: Icons.backpack_outlined,
              color: AppColors.green,
              title: 'Туслах товчнууд',
              children: const [
                _Helper(
                  Icons.backspace_outlined,
                  'Арилгах',
                  'Бүтээж буй үгээ цэвэрлэнэ.',
                ),
                _Helper(
                  Icons.shuffle,
                  'Холих',
                  'Бүх үсгийг шинээр өгнө: $shuffleCost зоос. '
                      'Зоос хүрэхгүй бол үнэгүй, гэхдээ ээлж дуусна.',
                ),
                _Helper(
                  Icons.swap_horiz,
                  'Солих',
                  'Нэг үсгийг солино: $swapCost зоос, ээлжид нэг удаа.',
                ),
                _Helper(
                  Icons.lightbulb_outline,
                  'Санамж',
                  'Тулаан бүрт $hintsPerBattle удаа үнэгүй.',
                ),
              ],
            ),
            _Section(
              icon: Icons.shield_outlined,
              color: AppColors.shield,
              title: 'Ээлж',
              children: const [
                _Line('Мангас дараа нь юу хийхийг урьдчилж харуулна.'),
                _Line(
                  'Бамбай цохилтыг эхэлж хүлээж авна, тулаан дуустал '
                  'хадгалагдана.',
                ),
                _Line(
                  'Хараал: зарим мангас $cursedTiles үсгийг нэг ээлжид '
                  'түгжинэ.',
                ),
              ],
            ),
            _Section(
              icon: Icons.landscape_outlined,
              color: AppColors.tileEdge,
              title: 'Саад ба босс',
              children: const [
                _Line('Өгүүлбэрээс тохирох үгийг олж, үсгээр эвлүүл.'),
                _Line(
                  '«Шифр» ($cipherCost зоос) хариу үгийг өгүүлбэр дээр '
                  'тодруулна.',
                ),
                _Line('Алдвал шийтгэлгүй. 3 алдвал сануулга гарна.'),
                _Line('Эр үг: А О У Я Ё Ы орсон, Э Ө Ү Е ороогүй үг.'),
                _Line(
                  'Лобсоголдой, Мартагдал зөвхөн 5 ба түүнээс урт үгэнд '
                  'ялагдана.',
                ),
                _Line('Атгаа хар мангас, Эргэлзээ зөвхөн эр үгэнд ялагдана.'),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

Color _effectColor(Effect effect) => switch (effect) {
  Effect.fire => AppColors.red,
  Effect.ice || Effect.water => AppColors.blue,
  Effect.poison || Effect.heal => AppColors.green,
  Effect.shield => AppColors.shield,
  Effect.weapon || Effect.none => AppColors.inkSoft,
};

/// Three steps in big numbered circles.
class _HowToPlay extends StatelessWidget {
  const _HowToPlay();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Panel(
      border: AppColors.gold,
      borderWidth: 2.5,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Яаж тоглох вэ?',
            textAlign: TextAlign.center,
            style: textStyle(22, weight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          for (final (n, text) in const [
            (1, 'Үсэг дээр дарж үг бүтээ'),
            (2, '«Цохих» товч дар'),
            (3, 'Урт, ховор үгээр мангасыг ял!'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$n',
                      style: textStyle(
                        18,
                        weight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: textStyle(16, weight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

/// A card with a round coloured icon beside its title.
class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.color,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final Color color;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Panel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, color: AppColors.white, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: textStyle(20, weight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 7, right: 8),
          child: Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.gold,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(child: Text(text, style: textStyle(15, height: 1.35))),
      ],
    ),
  );
}

/// A small rounded label.
class _Chip extends StatelessWidget {
  const _Chip(this.text, {this.color = AppColors.ink});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      text,
      style: textStyle(13, weight: FontWeight.w800, color: AppColors.white),
    ),
  );
}

/// A word laid out in letter tiles.
class _Tiles extends StatelessWidget {
  const _Tiles(this.word, {this.bottom = 10});

  final String word;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: bottom),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (i, letter) in word.split('').indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          LetterTile(letter, size: 44),
        ],
      ],
    ),
  );
}

/// ХАД worked out with strength 1: 3 × 10 + 1 × 5.
class _Example extends StatelessWidget {
  const _Example();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: context.colors.panelAlt,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        const _Tiles('ХАД', bottom: 0),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '3 × 10 + 5 = 35\n(Хүч 1 үед)',
            style: textStyle(14, weight: FontWeight.w800, height: 1.3),
          ),
        ),
      ],
    ),
  );
}

/// One of the helper buttons under the letters, with what it does.
class _Helper extends StatelessWidget {
  const _Helper(this.icon, this.name, this.text);

  final IconData icon;
  final String name;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: context.colors.panelAlt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.gold, width: 1.5),
          ),
          child: Icon(icon, size: 18, color: context.colors.deepAccent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$name. ',
                  style: textStyle(15, weight: FontWeight.w900),
                ),
                TextSpan(text: text, style: textStyle(15, height: 1.35)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
