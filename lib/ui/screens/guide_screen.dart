// «Яаж тоглох вэ?»: shown once, the first time «Тоглох» is pressed. Four steps
// in a few words and small pictures of tiles; the rules screen has the rest.
import 'package:flutter/material.dart';

import '../../game/letters.dart';
import '../../game/obstacle_run.dart';
import '../home_art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'map_screen.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) => GameScreen(
    header: const ScreenHeader(title: 'Заавар'),
    children: [
      Expanded(
        child: ListView(
          children: [
            const _Heading(),
            _Step(1, 'Үсгээс үг бүтээ', [
              'Дэлгэцийн доод талын үсгүүд дээр дарж 3 ба түүнээс урт үг угсар.',
              'Нэг үсгийг нэг үгэнд нэг л удаа ашиглана. Буруу үг бичвэл '
                  'зүгээр, дахин оролдоорой!',
            ], demo: const _Tiles('ХАД')),
            _Step(2, '«Цохих» товч дар', [
              'Үг урт, ховор үсэгтэй байх тусам цохилт хүчтэй.',
              'Ховор үсэг: ${rareLetters.join(' ')}',
            ], demo: const _Sum()),
            const _Step(3, 'Мангасыг ял', [
              'Та, мангас хоёр ээлжлэн цохилцоно. Мангас дараа нь юу хийхээ '
                  'урьдчилж харуулна.',
              'Мангасын амийг 0 болговол ялна. Сул талд нь тохирсон шидэт үг '
                  '(ГАЛ, МӨС, ХОР) илүү хүчтэй цохино.',
            ]),
            const _Step(4, 'Саадыг давж урагшил', [
              'Тулаан бүрийн өмнө үлгэрийн 4 саад тааралдана. Өгүүлбэрт '
                  'нуугдсан үгийг олж үсгээр эвлүүл.',
              'Гацвал «Шифр» ($cipherCost зоос) хариуг тодруулна. Алдвал '
                  'шийтгэлгүй.',
            ]),
            const _Tip(),
          ],
        ),
      ),
      const SizedBox(height: 10),
      FireButton(
        'Ойлголоо, эхэлье!',
        key: const Key('guide-start'),
        // Back from the map goes home, not back to the guide.
        onPressed: () => Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const MapScreen()),
        ),
      ),
    ],
  );
}

class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      children: [
        Text(
          'Яаж тоглох вэ?',
          textAlign: TextAlign.center,
          style: textStyle(26, weight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          'Дөрвөн алхамд суръя',
          textAlign: TextAlign.center,
          style: textStyle(15, weight: FontWeight.w700),
        ),
      ],
    ),
  );
}

/// A numbered step: its name, a few lines and an optional picture.
class _Step extends StatelessWidget {
  const _Step(this.number, this.title, this.lines, {this.demo});

  final int number;
  final String title;
  final List<String> lines;
  final Widget? demo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Panel(
      key: Key('guide-step-$number'),
      border: AppColors.gold,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.gold,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: textStyle(
                19,
                weight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: textStyle(19, weight: FontWeight.w900)),
                const SizedBox(height: 6),
                ?demo,
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(line, style: textStyle(15, height: 1.35)),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// A word laid out in letter tiles.
class _Tiles extends StatelessWidget {
  const _Tiles(this.word);

  final String word;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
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
class _Sum extends StatelessWidget {
  const _Sum();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: context.colors.panelAlt,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 6,
      children: [
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LetterTile('Х', size: 34),
            SizedBox(width: 4),
            LetterTile('А', size: 34),
            SizedBox(width: 4),
            LetterTile('Д', size: 34),
          ],
        ),
        Text('3 × 10 + 5 = 35', style: textStyle(16, weight: FontWeight.w900)),
      ],
    ),
  );
}

/// Where the rest is, and what coins are for.
class _Tip extends StatelessWidget {
  const _Tip();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      'Зоосоор дэлгүүрээс зэвсэг, хуяг авч баатраа хүчтэй болго. '
      'Дэлгэрэнгүйг нүүрний «Дүрэм» хэсгээс үзнэ.',
      textAlign: TextAlign.center,
      style: textStyle(14, height: 1.35),
    ),
  );
}
