// Figma screens «06 Ялалт» and «07 Ялагдал».
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_state.dart';
import '../../game/data.dart';
import '../../game/models.dart';
import '../../game/progress.dart';
import '../battle_hero.dart';
import '../home_art.dart';
import '../scenes.dart';
import '../svg_art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'shop_screen.dart';
import 'stage_screen.dart';

// The pictures are dark, so the text keeps these colours in both themes.
const _cream = Color(0xFFFFF1D0);
const _muted = Color(0xFFCDBB90);

const _greyscale = ColorFilter.matrix([
  0.21, 0.72, 0.07, 0, 0, //
  0.21, 0.72, 0.07, 0, 0, //
  0.21, 0.72, 0.07, 0, 0, //
  0, 0, 0, 1, 0, //
]);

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
    final book = stagesOf(stage.book);
    final next = won && stage.id < book.last.id
        ? book.firstWhere((s) => s.id == stage.id + 1)
        : null;
    final message = !won
        ? 'Хэрэглэлээ сольж дахин оролдоорой'
        : stage.book == Book.chronicle
        ? next == null
              ? 'Нууц товчоог бүтэн туулсан баатар!'
              : '${stage.label}: «${stage.name}» дууслаа'
        : next == null
        ? 'Бүх үлгэрийг аварсан баатар!'
        : '«${stage.name}» үлгэр сэргэлээ';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: homeNight,
        body: Stack(
          fit: StackFit.expand,
          children: [
            _ResultBackdrop(won: won, scene: stage.scene),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _summary(context, message)),
                        const SizedBox(height: 10),
                        if (!won) ...[
                          FireButton(
                            'Дахин оролдох',
                            key: const Key('retry'),
                            onPressed: () => _play(context, stage, retry: true),
                          ),
                          const SizedBox(height: 10),
                          GameButton(
                            'Хэрэглэл ба дэлгүүр',
                            kind: ButtonKind.gold,
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ShopScreen(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ] else if (next != null) ...[
                          FireButton(
                            'Дараагийн ${stage.book.unit}',
                            key: const Key('next-stage'),
                            onPressed: () => _play(context, next),
                          ),
                          const SizedBox(height: 10),
                        ],
                        GlassButton(
                          'Газрын зураг',
                          key: const Key('to-map'),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The title, the picture and the reward, in the middle of the room above
  /// the buttons; they scroll when they do not fit.
  Widget _summary(BuildContext context, String message) => LayoutBuilder(
    builder: (context, box) {
      final reward = this.reward;
      final won = reward != null;
      final figure = (box.maxHeight * (won ? 0.36 : 0.44)).clamp(110.0, 270.0);
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (won) ...[
                const Center(child: OlziiKnot(size: 40)),
                const SizedBox(height: 4),
              ],
              _Pop(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    // Room for the dark edge of the letters.
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: won
                        ? const GoldTitle('ЯЛАЛТ!', size: 64)
                        : const GoldTitle(
                            'ЯЛАГДЛАА',
                            size: 54,
                            colors: [
                              Color(0xFFFFE0D6),
                              Color(0xFFFF7A55),
                              Color(0xFFA82814),
                            ],
                          ),
                  ),
                ),
              ),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textStyle(15, weight: FontWeight.w500, color: _cream)
                    .copyWith(
                      shadows: const [
                        Shadow(color: Colors.black, blurRadius: 6),
                      ],
                    ),
              ),
              const SizedBox(height: 8),
              if (won)
                _Triumph(height: figure)
              else
                _Fallen(
                  art: stage.steps.whereType<BattleStep>().last.enemy.art,
                  height: figure,
                ),
              const SizedBox(height: 10),
              if (reward != null) _Reward(reward),
            ],
          ),
        ),
      );
    },
  );
}

/// The evening sky after a victory; the place of the fight, gone red, after a
/// defeat.
class _ResultBackdrop extends StatelessWidget {
  const _ResultBackdrop({required this.won, required this.scene});

  final bool won;
  final Scene scene;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (won)
        Image.asset(
          homeBackdropAsset,
          fit: BoxFit.cover,
          alignment: const Alignment(0.14, 0),
          excludeFromSemantics: true,
        )
      else
        SceneBackdrop(scene),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: won
                ? const [
                    Color(0xE0070A1C),
                    Color(0x8C070A1C),
                    Color(0xD9070A1C),
                    Color(0xFA070A1C),
                  ]
                : const [
                    Color(0xE6120608),
                    Color(0x802A0A0A),
                    Color(0xCC14060A),
                    Color(0xFA080406),
                  ],
            stops: const [0, 0.45, 0.7, 1],
          ),
        ),
      ),
    ],
  );
}

/// Grows into place once; still if the phone asks for less motion.
class _Pop extends StatelessWidget {
  const _Pop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 650),
    curve: Curves.easeOutBack,
    builder: (context, t, child) =>
        Transform.scale(scale: 0.6 + 0.4 * t, child: child),
    child: child,
  );
}

/// The hero in a burst of light.
class _Triumph extends StatelessWidget {
  const _Triumph({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: CustomPaint(
      painter: const _RaysPainter(),
      child: Center(
        child: BattleHeroPicture(size: height, glow: const Color(0xB3FFB347)),
      ),
    ),
  );
}

class _RaysPainter extends CustomPainter {
  const _RaysPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.height * 0.95;
    final rays = Path();
    for (var i = 0; i < 18; i++) {
      final from = i / 18 * 2 * pi;
      rays
        ..moveTo(centre.dx, centre.dy)
        ..lineTo(centre.dx + radius * cos(from), centre.dy + radius * sin(from))
        ..lineTo(
          centre.dx + radius * cos(from + 0.13),
          centre.dy + radius * sin(from + 0.13),
        )
        ..close();
    }
    canvas.drawPath(
      rays,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x59FFD66B), Color(0x00FFD66B)],
        ).createShader(Rect.fromCircle(center: centre, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) => false;
}

/// The enemy still standing, the hero down before it.
class _Fallen extends StatelessWidget {
  const _Fallen({required this.art, required this.height});

  final String art;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, box) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: EnemyPicture(
              art: art,
              width: min(box.maxWidth * 0.7, height * 1.4),
              height: height,
            ),
          ),
          // Slumped and drained of colour.
          Positioned(
            left: box.maxWidth * 0.06,
            bottom: -height * 0.02,
            child: Opacity(
              opacity: 0.6,
              child: Transform.rotate(
                angle: -0.55,
                alignment: Alignment.bottomCenter,
                child: ColorFiltered(
                  colorFilter: _greyscale,
                  child: BattleHeroPicture(size: height * 0.62),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// What the stage paid: coins, experience and sometimes a new piece of gear.
class _Reward extends StatelessWidget {
  const _Reward(this.reward);

  final StageReward reward;

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.of(context).progress;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xEB0E1330),
        border: Border.all(color: AppColors.gold, width: 2),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Gain('+${reward.gold}', 'зоос', const [
                  Color(0xFFFFE9A8),
                  Color(0xFFC47A1E),
                ]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Gain('+${reward.xp}', 'туршлага', const [
                  Color(0xFF9BE0FF),
                  Color(0xFF2E7DB5),
                ]),
              ),
            ],
          ),
          if (reward.levelledUp) ...[
            const SizedBox(height: 8),
            Text(
              'Түвшин ахилаа: ${progress.level}',
              textAlign: TextAlign.center,
              style: textStyle(
                15,
                weight: FontWeight.w900,
                color: AppColors.goldLight,
              ),
            ),
          ],
          if (reward.item case final item?) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppColors.parchment,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ArtView(item.art, size: 50, zoom: true),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Шинэ хэрэгсэл: ${item.name}\n${item.bonusText}',
                    style: textStyle(
                      14,
                      weight: FontWeight.w700,
                      color: _cream,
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
            style: textStyle(12, color: _muted),
          ),
        ],
      ),
    );
  }
}

/// One gain: a coin of its own colour beside the amount.
class _Gain extends StatelessWidget {
  const _Gain(this.amount, this.name, this.colors);

  final String amount;
  final String name;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFF1D2752),
      borderRadius: BorderRadius.circular(12),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: colors,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                amount,
                style: textStyle(20, weight: FontWeight.w900, color: _cream),
              ),
              Text(name, style: textStyle(11, color: _muted)),
            ],
          ),
        ],
      ),
    ),
  );
}
