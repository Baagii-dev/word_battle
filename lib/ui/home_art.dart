// The pieces of the home screen's key art: the painted steppe, the gold title,
// the hero with floating letters and the buttons. The picture is always an
// evening sky, so these keep their own colours in both themes.
import 'dart:async';
import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'battle_hero.dart';
import 'theme.dart';

const homeBackdropAsset = 'assets/images/home_bg.jpg';

/// The colour of the sky above the picture.
const homeNight = Color(0xFF0C1128);

const _cream = Color(0xFFFFF1D0);
const _glass = Color(0xAD0E1020);

/// The steppe and the many-headed mangas in the storm clouds, darkened at the
/// top for the title and at the bottom for the buttons.
class HomeBackdrop extends StatelessWidget {
  const HomeBackdrop({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: homeNight)),
        // Set low, so that the demon looks out from behind the hero.
        Positioned(
          top: box.maxHeight * 0.113,
          left: 0,
          width: box.maxWidth,
          height: box.maxHeight,
          child: Image.asset(
            homeBackdropAsset,
            fit: BoxFit.cover,
            alignment: const Alignment(-0.31, 0),
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  homeNight,
                  homeNight,
                  Color(0x730C1128),
                  Color(0x000C1128),
                  Color(0x0008060E),
                  Color(0xB308060E),
                  Color(0xF208060E),
                ],
                stops: [0, 0.113, 0.214, 0.305, 0.59, 0.78, 1],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// One line of the title: gold letters with a dark edge.
class GoldTitle extends StatelessWidget {
  const GoldTitle(
    this.text, {
    super.key,
    required this.size,
    this.colors = const [
      Color(0xFFFFF4C2),
      Color(0xFFFFCF52),
      Color(0xFFC47A1E),
    ],
  });

  final String text;
  final double size;

  /// From the top of the letters to their foot.
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    // Nothing is inherited, so that both layers measure exactly the same.
    final style = TextStyle(
      inherit: false,
      fontFamily: 'Roboto',
      fontSize: size,
      fontWeight: FontWeight.w900,
      height: 1,
      letterSpacing: 0,
      textBaseline: TextBaseline.alphabetic,
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        // The edge is RichText, so that the word is only one Text.
        ExcludeSemantics(
          child: RichText(
            textScaler: MediaQuery.textScalerOf(context),
            text: TextSpan(
              text: text,
              style: style.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = size * 0.1
                  ..strokeJoin = StrokeJoin.round
                  ..color = const Color(0xFF3A1606),
                shadows: const [
                  Shadow(
                    color: Color(0xBF000000),
                    offset: Offset(0, 6),
                    blurRadius: 12,
                  ),
                  Shadow(color: Color(0x59FF9A2E), blurRadius: 28),
                ],
              ),
            ),
          ),
        ),
        // The mask is larger than the line: the breve of «Й», the feet of «Д»
        // and the leg of «Я» reach outside it and would stay white.
        Positioned.fill(
          child: OverflowBox(
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: colors,
                stops: const [0.2, 0.5, 0.82],
              ).createShader(bounds),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: size * 0.25,
                  vertical: size * 0.25,
                ),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: style.copyWith(color: AppColors.white),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The name with its ornaments: the knot above and the sword below. Also drawn
/// into the launch screen by tool/make_icon_test.dart.
class GameLogo extends StatelessWidget {
  const GameLogo({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      OlziiKnot(size: 40),
      SizedBox(height: 6),
      GoldTitle('ҮГИЙН', size: 82),
      GoldTitle('ДОМОГ', size: 74),
      SizedBox(height: 14),
      CustomPaint(size: Size(250, 22), painter: _SwordPainter()),
    ],
  );
}

/// The өлзий knot in gold.
class OlziiKnot extends StatelessWidget {
  const OlziiKnot({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _KnotPainter());
}

/// Two loops across and two down, stood on its corner.
class _KnotPainter extends CustomPainter {
  const _KnotPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 120)
      ..translate(60, 60)
      ..rotate(pi / 4)
      ..translate(-60, -60);
    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.goldLight;
    for (final loop in const [
      Rect.fromLTWH(20, 36, 80, 16),
      Rect.fromLTWH(20, 68, 80, 16),
      Rect.fromLTWH(36, 20, 16, 80),
      Rect.fromLTWH(68, 20, 16, 80),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(loop, const Radius.circular(5)),
        gold,
      );
    }
  }

  @override
  bool shouldRepaint(_KnotPainter oldDelegate) => false;
}

/// A sword lying under the name, drawn in a 460 x 40 box.
class _SwordPainter extends CustomPainter {
  const _SwordPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 460, size.height / 40);
    final blade = Path()
      ..moveTo(0, 20)
      ..cubicTo(80, 12, 260, 12, 360, 16)
      ..lineTo(360, 24)
      ..cubicTo(260, 28, 80, 28, 0, 20)
      ..close();
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF3A1606);
    void part(Path path, Color color) => canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(path, edge);

    part(blade, const Color(0xFFDCE3EC));
    part(Path()..addRect(const Rect.fromLTWH(362, 4, 10, 32)), AppColors.gold);
    part(
      Path()..addRect(const Rect.fromLTWH(372, 14, 58, 12)),
      const Color(0xFF7A3B18),
    );
    part(Path()..addOval(const Rect.fromLTWH(430, 8, 24, 24)), AppColors.gold);
  }

  @override
  bool shouldRepaint(_SwordPainter oldDelegate) => false;
}

/// A slow swell, a rest, and again. A movement that never stopped would redraw
/// the screen for ever (and widget tests would never settle).
class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.builder});

  /// [wave] goes from 0 up to 1 and back.
  final Widget Function(BuildContext context, double wave) builder;

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _swell =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1800),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _later();
      });
  Timer? _timer;

  /// The phone asks for less motion.
  bool _still = false;

  @override
  void initState() {
    super.initState();
    _later();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
  }

  void _later() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted && !_still) _swell.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _swell.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _swell,
    builder: (context, _) =>
        widget.builder(context, sin(pi * _swell.value).abs()),
  );
}

/// The hero in a warm light, with the letters of «ХҮЧ» (power) around him.
class HomeStage extends StatelessWidget {
  const HomeStage({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = min(box.maxWidth, box.maxHeight);
      final tile = side * 0.13;
      Widget letter(
        String char,
        Offset centre,
        double degrees,
        double lift,
        double wave,
      ) => Positioned(
        left: side * centre.dx - tile / 2,
        top: side * centre.dy - tile / 2 - lift * wave,
        child: Transform.rotate(
          angle: degrees * pi / 180,
          child: _Rune(char, size: tile),
        ),
      );
      return Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox.square(
          dimension: side,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // A soft dark patch, so that he stands on the grass.
              Positioned(
                left: side * 0.24,
                width: side * 0.52,
                top: side * (112 / 120) - side * 0.045,
                height: side * 0.09,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 0.5,
                      transform: _Flatten(),
                      colors: [Color(0xB3000000), Color(0x00000000)],
                    ),
                  ),
                ),
              ),
              ExcludeSemantics(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0x99FFAD40),
                      BlendMode.srcIn,
                    ),
                    child: BattleHeroPicture(size: side),
                  ),
                ),
              ),
              LivingFigure(
                turn: 0,
                attacked: false,
                struck: false,
                defeated: false,
                child: BattleHeroPicture(size: side),
              ),
              Positioned.fill(
                child: ExcludeSemantics(
                  child: Pulse(
                    builder: (context, wave) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        letter('Х', const Offset(0.16, 0.29), -12, 8, wave),
                        letter('Ү', const Offset(0.22, 0.61), 11, 5, wave),
                        letter('Ч', const Offset(0.85, 0.48), -8, 7, wave),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Squeezes a round gradient into the oval of its box.
class _Flatten extends GradientTransform {
  const _Flatten();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    // A radius of 0.5 is half of the shorter side: stretch it sideways.
    final wide = bounds.width / bounds.height;
    return Matrix4.identity()
      ..translateByDouble(bounds.center.dx, bounds.center.dy, 0, 1)
      ..scaleByDouble(wide, 1, 1, 1)
      ..translateByDouble(-bounds.center.dx, -bounds.center.dy, 0, 1);
  }
}

/// A glowing letter tile. Only decoration: it cannot be tapped.
class _Rune extends StatelessWidget {
  const _Rune(this.letter, {required this.size});

  final String letter;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFE9AE), Color(0xFFF0BC55)],
      ),
      border: Border.all(color: const Color(0xFF9C6422), width: 2.5),
      borderRadius: BorderRadius.circular(size * 0.23),
      boxShadow: const [
        BoxShadow(color: Color(0xBFFFB02E), blurRadius: 22),
        BoxShadow(color: Color(0xFF7A4A12), offset: Offset(0, 4)),
      ],
    ),
    child: Text(
      letter,
      textScaler: TextScaler.noScaling,
      style: textStyle(
        size * 0.58,
        weight: FontWeight.w900,
        color: AppColors.ink,
        height: 1,
      ),
    ),
  );
}

/// The one button that asks to be pressed.
class PlayButton extends StatelessWidget {
  const PlayButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      label: 'Тоглох',
      excludeSemantics: true,
      onTap: onPressed,
      child: Pulse(
        builder: (context, wave) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF0643A), Color(0xFFC93A1F), Color(0xFF8E2412)],
              stops: [0, 0.55, 1],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xB3FF6A2A),
                blurRadius: 22 + 18 * wave,
                spreadRadius: 3 * wave,
              ),
              const BoxShadow(color: Color(0xFF5A1408), offset: Offset(0, 5)),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onPressed,
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: AppColors.goldLight, width: 2.5),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: _cream,
                        size: 36,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'ТОГЛОХ',
                        style: textStyle(
                          25,
                          weight: FontWeight.w900,
                          color: _cream,
                        ).copyWith(letterSpacing: 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The red and gold button for the next step.
class FireButton extends StatelessWidget {
  const FireButton(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF0643A), Color(0xFFC93A1F), Color(0xFF8E2412)],
            stops: [0, 0.55, 1],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x99FF6A2A), blurRadius: 20),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: AppColors.goldLight, width: 2),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: textStyle(18, weight: FontWeight.w900, color: _cream),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The quieter buttons under «Тоглох».
class GlassButton extends StatelessWidget {
  const GlassButton(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: _glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xCCE9B44C), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: textStyle(16, weight: FontWeight.w700, color: _cream),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A round button in the top bar.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: _glass,
      shape: const CircleBorder(
        side: BorderSide(color: Color(0xB3E9B44C), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox.square(
          dimension: 44,
          child: Icon(icon, color: AppColors.goldLight),
        ),
      ),
    ),
  );
}
