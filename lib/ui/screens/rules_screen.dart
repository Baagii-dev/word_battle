// Figma screen «08 Дүрэм».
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
  Widget build(BuildContext context) {
    final sections = <(String, List<String>)>[
      (
        'Үг бүтээх',
        [
          'Дор хаяж 3 үсэгтэй, толь бичигт байгаа үг бүтээнэ.',
          'Нэг нүдний үсгийг нэг үгэнд нэг л удаа ашиглана.',
          'Буруу үг ээлж алдуулахгүй.',
        ],
      ),
      (
        'Гэмтэл',
        [
          'Урт × 10 + Хүч × 5.',
          'Ховор үсэг (${rareLetters.join(' ')}) тус бүр +15.',
          'Алтан нүд +15. Сул тал ×1.5, тэсвэр ×0.5.',
          'Нэг тулаанд давтсан үг тэн хагас хүчтэй.',
        ],
      ),
      (
        'Шидэт үг',
        [
          for (final entry in spellWords.entries)
            '${entry.key.label}: ${entry.value.join(', ')}',
        ],
      ),
      (
        'Ээлж',
        [
          'Дайсны дараагийн үйлдлийг урьдчилан харуулна.',
          'Бамбай цохилтыг эхэлж хорооно, тулаан дуустал хадгалагдана.',
          'Холих: $shuffleCost зоос (хүрэхгүй бол үнэгүй), ээлж зарцуулна.',
          'Санамж: тулаан бүрт $hintsPerBattle удаа, үнэгүй.',
          'Хараал: зарим дайсан $cursedTiles үсгийг нэг ээлжид түгжинэ.',
          'Үсэг солих: $swapCost зоос, ээлжид нэг удаа.',
        ],
      ),
      (
        'Саад ба босс',
        [
          'Саад бүрийн өгүүлбэрээс тохирох үгийг өөрөө олж, нүднүүдээс эвлүүлнэ.',
          '«Шифр» ($cipherCost зоос) хариу үгийг өгүүлбэр дээр тодруулна.',
          'Алдахад шийтгэлгүй; 3 алдааны дараа сануулна.',
          'Эр үг: А О У Я Ё Ы орсон, Э Ө Ү Е ороогүй үг.',
          'Лобсоголдой, Мартагдал зөвхөн 5 ба түүнээс дээш үсэгтэй үгэнд ялагдана.',
          'Атгаа хар мангас, Эргэлзээ зөвхөн эр үгэнд ялагдана.',
        ],
      ),
    ];
    return GameScreen(
      header: const ScreenHeader(title: 'Дүрэм'),
      children: [
        Expanded(
          child: ListView(
            children: [
              for (final (title, lines) in sections)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: textStyle(18, weight: FontWeight.w900),
                        ),
                        for (final line in lines)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '•  $line',
                              style: textStyle(14, height: 1.3),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
