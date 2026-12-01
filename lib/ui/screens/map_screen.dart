// Figma screen «02 Аяллын зам».
import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../game/data.dart';
import '../../game/models.dart';
import '../../game/progress.dart';
import '../scenes.dart';
import '../svg_art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'reader_screen.dart';
import 'shop_screen.dart';
import 'stage_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  Book _book = Book.tales;

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.of(context).progress;
    return GameScreen(
      header: ScreenHeader(title: 'Аяллын зам', gold: progress.gold),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.colors.deep,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Түвшин ${progress.level}',
                    style: textStyle(
                      14,
                      weight: FontWeight.w700,
                      color: context.colors.onDeep,
                    ),
                  ),
                  Text(
                    '${progress.xpIntoLevel} / $xpPerLevel туршлага',
                    style: textStyle(12, color: context.colors.onDeep),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              MeterBar(
                value: progress.xpIntoLevel,
                max: xpPerLevel,
                color: AppColors.gold,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final book in Book.values) ...[
              if (book.index > 0) const SizedBox(width: 8),
              Expanded(
                child: GameButton(
                  book.title,
                  key: Key('book-${book.name}'),
                  kind: book == _book ? ButtonKind.gold : ButtonKind.secondary,
                  height: 40,
                  fontSize: 14,
                  onPressed: () => setState(() => _book = book),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView(
            // Each book starts at its top.
            key: ValueKey(_book),
            children: [
              for (final stage in stagesOf(_book))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _StageCard(
                    stage: stage,
                    cleared: progress.cleared.contains(stage.id),
                    unlocked: progress.isUnlocked(stage),
                  ),
                ),
            ],
          ),
        ),
        GameButton(
          'Хэрэглэл ба дэлгүүр',
          key: const Key('shop'),
          kind: ButtonKind.gold,
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const ShopScreen())),
        ),
      ],
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({
    required this.stage,
    required this.cleared,
    required this.unlocked,
  });

  final Stage stage;
  final bool cleared;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final boss = stage.steps.whereType<BattleStep>().last.enemy;
    final obstacles = stage.steps.whereType<ObstacleStep>().length;
    // The chronicle's opponents are hardships, not people or monsters.
    final fight = stage.book == Book.chronicle
        ? 'Сорилт'
        : boss.isBoss
        ? 'Босс'
        : 'Тулаан';
    final sequence = 'Саад ×$obstacles · $fight: ${boss.name}';
    final (status, statusColor) = cleared
        ? ('Сургамж: ${stage.tale.moral}', context.colors.success)
        : unlocked
        ? ('Тоглох боломжтой', context.colors.danger)
        : ('Түгжээтэй', context.colors.textMuted);
    final open = unlocked && !cleared;
    return Opacity(
      opacity: unlocked ? 1 : 0.55,
      child: Semantics(
        button: unlocked,
        enabled: unlocked,
        child: GestureDetector(
          key: Key('stage-${stage.id}'),
          onTap: unlocked
              ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StageScreen(stage: stage),
                  ),
                )
              : null,
          child: Panel(
            color: unlocked ? context.colors.panel : context.colors.panelAlt,
            border: open ? AppColors.gold : context.colors.panelBorder,
            borderWidth: open ? 4 : 1.5,
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: SceneView(
                          sceneArt(context, stage.scene),
                          child: Center(child: ArtView(boss.art, size: 62)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${stage.number}. ${stage.name}',
                            style: textStyle(17, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            sequence,
                            style: textStyle(
                              13,
                              color: context.colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            status,
                            style: textStyle(
                              12,
                              weight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      unlocked ? Icons.chevron_right : Icons.lock,
                      color: context.colors.text,
                    ),
                  ],
                ),
                // A finished story can be read again without replaying it.
                if (cleared) ...[
                  const SizedBox(height: 10),
                  GameButton(
                    ReaderScreen.buttonLabel(stage.book),
                    key: Key('read-${stage.id}'),
                    kind: ButtonKind.secondary,
                    height: 40,
                    fontSize: 14,
                    onPressed: () => ReaderScreen.open(context, stage),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
