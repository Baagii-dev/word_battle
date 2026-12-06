// Figma screen «Бүтэн үлгэр»: a stage's whole story on one scrolling page.
import 'package:flutter/material.dart';

import '../../game/models.dart';
import '../theme.dart';
import '../widgets.dart';

class ReaderScreen extends StatelessWidget {
  const ReaderScreen({super.key, required this.stage});

  final Stage stage;

  /// What the buttons leading here say.
  static String buttonLabel(Book book) =>
      book == Book.tales ? 'Бүтэн үлгэр унших' : 'Өгүүллийг бүтнээр унших';

  static void open(BuildContext context, Stage stage) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => ReaderScreen(stage: stage)));

  @override
  // Reads the painted screens' colours, like the rest of the screen.
  Widget build(BuildContext context) =>
      PaintedTheme(child: Builder(builder: _build));

  Widget _build(BuildContext context) {
    final tale = stage.tale;
    final sections = [
      ('Эхлэл', tale.intro),
      ('Замд', tale.paths),
      ('Төгсгөл', tale.outro),
    ];
    return GameScreen(
      // The chronicle's pages are a summary, not the chapter itself.
      header: ScreenHeader(
        title: stage.book == Book.tales
            ? 'Бүтэн үлгэр'
            : 'Бүлгийн товч өгүүлэл',
      ),
      children: [
        Expanded(
          child: Panel(
            padding: const EdgeInsets.all(18),
            child: SingleChildScrollView(
              key: const Key('reader'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    stage.name,
                    style: textStyle(22, weight: FontWeight.w900),
                  ),
                  if (tale.subtitle.isNotEmpty)
                    Text(
                      tale.subtitle,
                      style: textStyle(13, color: context.colors.textMuted),
                    ),
                  for (final (heading, paragraphs) in sections) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Text(
                        heading,
                        style: textStyle(
                          15,
                          weight: FontWeight.w900,
                          color: context.colors.title,
                        ),
                      ),
                    ),
                    for (final paragraph in paragraphs)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text.rich(
                          _marked(paragraph),
                          style: textStyle(17, height: 1.45),
                        ),
                      ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'Сургамж: ${tale.moral}',
                    style: textStyle(
                      16,
                      weight: FontWeight.w700,
                      color: context.colors.info,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The paragraph without its brackets; the words that were in them are bold.
  TextSpan _marked(String paragraph) {
    // Splitting at either bracket leaves the marked words at odd positions.
    final parts = paragraph.split(RegExp(r'[\[\]]'));
    return TextSpan(
      children: [
        for (final (i, part) in parts.indexed)
          TextSpan(
            text: part,
            style: i.isOdd
                ? const TextStyle(fontWeight: FontWeight.w900)
                : null,
          ),
      ],
    );
  }
}
