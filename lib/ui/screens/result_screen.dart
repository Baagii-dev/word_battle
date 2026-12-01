// Figma screens «06 Ялалт» and «07 Ялагдал».
import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../game/data.dart';
import '../../game/models.dart';
import '../../game/progress.dart';
import '../svg_art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'shop_screen.dart';
import 'stage_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen.victory({
    super.key,
    required this.stage,
    required StageReward this.reward,
  });

  const ResultScreen.defeat({super.key, required this.stage}) : reward = null;

  final Stage stage;
  final StageReward? reward;

  void _play(BuildContext context, Stage next, {bool retry = false}) =>
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => StageScreen(stage: next, skipIntro: retry),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final reward = this.reward;
    final won = reward != null;
    final progress = AppScope.of(context).progress;
    final book = stagesOf(stage.book);
    final next = won && stage.id < book.last.id
        ? book.firstWhere((s) => s.id == stage.id + 1)
        : null;
    return GameScreen(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    won ? 'ЯЛАЛТ!' : 'ЯЛАГДЛАА',
                    textAlign: TextAlign.center,
                    style: textStyle(
                      40,
                      weight: FontWeight.w900,
                      color: won ? context.colors.title : context.colors.danger,
                    ),
                  ),
                  Text(
                    !won
                        ? 'Хэрэглэлээ сольж дахин оролдоорой'
                        : stage.book == Book.chronicle
                        ? next == null
                              ? 'Нууц товчоог бүтэн туулсан баатар!'
                              : '${stage.label}: «${stage.name}» дууслаа'
                        : next == null
                        ? 'Бүх үлгэрийг аварсан баатар!'
                        : '«${stage.name}» үлгэр сэргэлээ',
                    textAlign: TextAlign.center,
                    style: textStyle(
                      15,
                      color: context.colors.onBackgroundMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Center(child: HeroView(size: 170)),
                  const SizedBox(height: 16),
                  if (reward != null)
                    Panel(
                      border: AppColors.gold,
                      borderWidth: 3,
                      child: Column(
                        children: [
                          _line('Зоос', '+${reward.gold}'),
                          _line('Туршлага', '+${reward.xp}'),
                          if (reward.levelledUp)
                            _line('Түвшин ахилаа', '${progress.level}'),
                          if (reward.item case final item?) ...[
                            const Divider(),
                            Row(
                              children: [
                                ArtView(item.art, size: 64, zoom: true),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Шинэ хэрэгсэл: ${item.name}\n${item.bonusText}',
                                    style: textStyle(
                                      15,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 10),
                          MeterBar(
                            value: progress.xpIntoLevel,
                            max: xpPerLevel,
                            color: AppColors.gold,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Түвшин ${progress.level} · ${progress.xpIntoLevel} / $xpPerLevel',
                            style: textStyle(
                              12,
                              color: context.colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (!won) ...[
          GameButton(
            'Дахин оролдох',
            key: const Key('retry'),
            onPressed: () => _play(context, stage, retry: true),
          ),
          const SizedBox(height: 8),
          GameButton(
            'Хэрэглэл ба дэлгүүр',
            kind: ButtonKind.gold,
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const ShopScreen())),
          ),
          const SizedBox(height: 8),
        ] else if (next != null) ...[
          GameButton(
            'Дараагийн ${stage.book.unit}',
            key: const Key('next-stage'),
            onPressed: () => _play(context, next),
          ),
          const SizedBox(height: 8),
        ],
        GameButton(
          'Газрын зураг',
          key: const Key('to-map'),
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: textStyle(16)),
        Text(value, style: textStyle(18, weight: FontWeight.w900)),
      ],
    ),
  );
}
