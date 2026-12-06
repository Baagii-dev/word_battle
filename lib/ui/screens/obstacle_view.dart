// Figma screen «04 Саад».
import 'dart:math';

import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../feedback.dart';
import '../../game/models.dart';
import '../../game/obstacle_run.dart';
import '../../game/progress.dart';
import '../battle_hero.dart';
import '../scenes.dart';
import '../svg_art.dart';
import '../theme.dart';
import '../widgets.dart';

class ObstacleView extends StatefulWidget {
  const ObstacleView({
    super.key,
    required this.title,
    required this.run,
    required this.gold,
    required this.onSpend,
    required this.scene,
    required this.onDone,
    this.painting,
  });

  final String title;
  final ObstacleRun run;
  final int gold;

  /// Takes coins from the stage's purse; false if there are too few.
  final bool Function(int amount) onSpend;
  final Scene scene;
  final VoidCallback onDone;

  /// The obstacle's painted picture; without one its drawing is shown.
  final String? painting;

  @override
  State<ObstacleView> createState() => _ObstacleViewState();
}

class _ObstacleViewState extends State<ObstacleView> {
  final List<int> _picks = [];
  String? _error;
  late int _gold = widget.gold;

  ObstacleRun get run => widget.run;

  bool get _canOpenCipher => !run.cipherOpen && _gold >= cipherCost;

  void _openCipher() {
    if (!_canOpenCipher || !widget.onSpend(cipherCost)) return;
    setState(() {
      _gold -= cipherCost;
      run.cipherOpen = true;
    });
  }

  void _tapTile(int index) {
    if (run.solved) return;
    setState(() {
      _error = null;
      _picks.contains(index) ? _picks.remove(index) : _picks.add(index);
    });
  }

  void _submit() {
    final ok = run.submit(_picks);
    playFeedback(AppScope.of(context).progress, ok ? Sfx.solved : Sfx.invalid);
    setState(() {
      if (!ok) {
        _error = '«${run.wordAt(_picks)}» тус болсонгүй';
        _picks.clear();
      }
    });
  }

  @override
  // Reads the painted screens' colours, like the rest of the screen.
  Widget build(BuildContext context) =>
      PaintedTheme(child: Builder(builder: _build));

  Widget _build(BuildContext context) {
    final obstacle = run.obstacle;
    final solved = run.solved;
    return GameScreen(
      header: ScreenHeader(title: widget.title, gold: _gold),
      children: [
        Expanded(
          child: Panel(
            child: LayoutBuilder(
              builder: (context, box) {
                if (solved) {
                  return Center(
                    child: SingleChildScrollView(
                      child: StepDoneCard(
                        title: 'Саадыг давлаа!',
                        message:
                            '«${run.solvedWith}» — +$obstacleGold зоос, +$obstacleXp туршлага',
                        button: 'Цааш явах',
                        onContinue: widget.onDone,
                      ),
                    ),
                  );
                }
                final art = (box.maxHeight * 0.38).clamp(78.0, 160.0);
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          children: [
                            Text(
                              obstacle.name,
                              style: textStyle(22, weight: FontWeight.w900),
                            ),
                            const SizedBox(height: 8),
                            _Sentence(obstacle, revealed: run.cipherOpen),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: _Picture(
                            scene: widget.scene,
                            art: obstacle.art,
                            painting: widget.painting,
                            height: art + 16,
                          ),
                        ),
                        Column(
                          children: [
                            Text(
                              'Юу хэрэгтэй вэ?',
                              textAlign: TextAlign.center,
                              style: textStyle(
                                15,
                                weight: FontWeight.w700,
                                color: context.colors.info,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: 230,
                              child: GameButton(
                                run.cipherOpen
                                    ? 'Шифр нээгдсэн'
                                    : 'Шифр · $cipherCost зоос',
                                key: const Key('cipher'),
                                kind: ButtonKind.gold,
                                height: 40,
                                fontSize: 14,
                                onPressed: _canOpenCipher ? _openCipher : null,
                              ),
                            ),
                            if (run.hint != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                run.hint!,
                                key: const Key('hint'),
                                textAlign: TextAlign.center,
                                style: textStyle(
                                  14,
                                  weight: FontWeight.w700,
                                  color: context.colors.danger,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        WordBar(
          tiles: run.board,
          picks: _picks,
          caption:
              _error ??
              (_picks.isEmpty ? 'Тохирох үгийг эвлүүл' : run.wordAt(_picks)),
          captionColor: _error == null
              ? context.colors.textMuted
              : context.colors.danger,
          onRemove: _tapTile,
        ),
        const SizedBox(height: 8),
        TileRack(tiles: run.board, picks: _picks, onTap: _tapTile),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GameButton(
                'Арилгах',
                key: const Key('clear'),
                kind: ButtonKind.secondary,
                onPressed: solved || _picks.isEmpty
                    ? null
                    : () => setState(_picks.clear),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: GameButton(
                'Давах',
                key: const Key('attack'),
                onPressed: solved || _picks.isEmpty ? null : _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The hero before the obstacle, in the painted setting. The obstacle itself
/// is shown on a card: its painting, or else its drawing.
class _Picture extends StatelessWidget {
  const _Picture({
    required this.scene,
    required this.art,
    required this.painting,
    required this.height,
  });

  final Scene scene;
  final String art;
  final String? painting;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SceneBackdrop(scene),
          LayoutBuilder(
            builder: (context, box) {
              final card = min(box.maxHeight * 0.78, box.maxWidth * 0.46);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: box.maxWidth * 0.03,
                    bottom: 0,
                    child: BattleHeroPicture(size: box.maxHeight * 0.96),
                  ),
                  Positioned(
                    right: box.maxWidth * 0.07,
                    top: (box.maxHeight - card) / 2,
                    child: Container(
                      width: card,
                      height: card,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xF2F4E4C1),
                        border: Border.all(color: AppColors.gold, width: 3),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(color: Color(0x99000000), blurRadius: 14),
                        ],
                      ),
                      child: switch (painting) {
                        null => ArtView(art, size: card - 14),
                        // It fills the card inside the gold edge.
                        final asset => ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.asset(
                            asset,
                            width: card,
                            height: card,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.medium,
                            excludeFromSemantics: true,
                          ),
                        ),
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

/// The tale's sentence. The player has to find the word that clears the
/// obstacle in it; once the cipher is paid for, that word stands out.
class _Sentence extends StatelessWidget {
  const _Sentence(this.obstacle, {required this.revealed});

  final Obstacle obstacle;
  final bool revealed;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        for (final part in obstacle.parts)
          TextSpan(
            text: part.text,
            style: revealed && part.marked
                ? TextStyle(
                    fontWeight: FontWeight.w900,
                    color: context.colors.danger,
                    decoration: TextDecoration.underline,
                    decorationColor: context.colors.danger,
                  )
                : null,
          ),
      ],
    ),
    key: const Key('sentence'),
    textAlign: TextAlign.center,
    style: textStyle(16, height: 1.4),
  );
}
