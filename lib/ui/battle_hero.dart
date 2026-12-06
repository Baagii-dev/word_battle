// The painted figures: the hero and the enemies. In a fight a figure breathes
// while waiting, lunges when its blow lands, flinches when struck and slumps
// when defeated.
//
// Once the gear paintings are in (see [wornPaintings]), the painted hero
// wears what the player has equipped; until then he is shown fully geared.
import 'dart:async';
import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../game/models.dart';
import 'svg_art.dart';

const battleHeroAsset = 'assets/images/hero.png';

/// The hero painted without gear: [battleHeroAsset] at twice its size, with
/// transparent rows added above the head so tall hats fit.
const heroBaseAsset = 'assets/images/hero_base.png';

/// How much taller [heroBaseAsset]'s frame is than the hero in it (2180 rows
/// for 2000): the picture is scaled up by this, from the feet, so that the
/// hero stands as tall as in [battleHeroAsset] and a hat may rise above the
/// box.
const _baseHeadroom = 2180 / 2000;

/// Items painted as worn by the hero: `assets/images/worn_<id>.png`, the same
/// frame as [heroBaseAsset], transparent but for the item (see
/// tool/place_worn.py). Add an item's id here once its layer is in; while
/// this is empty the hero stays [battleHeroAsset].
const wornPaintings = <String>{
  'cap',
  'helmet',
  'bow',
  'amulet',
  'snuff',
  'boots',
  'mail',
  'deel',
  'sword',
  'axe',
};

String wornAsset(String id) => 'assets/images/worn_$id.png';

/// Back to front: the robe under everything, the weapon on top.
const _wornOrder = [
  Slot.armor,
  Slot.boots,
  Slot.charm,
  Slot.helmet,
  Slot.weapon,
];

/// The pictures that make up the painted hero wearing [equipped], back to
/// front.
List<String> heroPaintingLayers(Map<Slot, String> equipped) {
  if (wornPaintings.isEmpty) return const [battleHeroAsset];
  return [
    heroBaseAsset,
    for (final slot in _wornOrder)
      if (equipped[slot] case final id? when wornPaintings.contains(id))
        wornAsset(id),
  ];
}

/// The painted picture of an enemy, assets/images/«art».png.
class EnemyPainting {
  const EnemyPainting(
    this.aspect,
    this.face,
    this.span, {
    this.floats = false,
    this.glow,
  });

  /// Width divided by height.
  final double aspect;

  /// Where the face is, as parts of the picture's width and height.
  final Offset face;

  /// The part of the picture's width that a portrait shows.
  final double span;

  /// Hovers over its shadow.
  final bool floats;

  /// A light around the edge, for a dark figure on a dark setting.
  final Color? glow;
}

/// Every enemy of the two books, by art name. A new enemy without a painting
/// falls back to its drawing.
const paintedEnemies = {
  // The tales.
  'wolf': EnemyPainting(800 / 490, Offset(0.09, 0.59), 0.18),
  'sun': EnemyPainting(607 / 640, Offset(0.27, 0.55), 0.55, floats: true),
  'bear': EnemyPainting(485 / 640, Offset(0.27, 0.09), 0.34),
  'mangas': EnemyPainting(
    543 / 640,
    Offset(0.45, 0.2),
    0.4,
    glow: Color(0xE6FF5A2A),
  ),
  'lobsogoldoi': EnemyPainting(
    489 / 640,
    Offset(0.46, 0.17),
    0.4,
    glow: Color(0x99FFC15A),
  ),
  // The Secret History.
  'blizzard': EnemyPainting(585 / 640, Offset(0.36, 0.09), 0.3),
  'trial_lonely': EnemyPainting(
    369 / 640,
    Offset(0.2, 0.09),
    0.38,
    glow: Color(0xCC9FC4FF),
  ),
  'trial_night': EnemyPainting(
    640 / 632,
    Offset(0.33, 0.18),
    0.3,
    glow: Color(0xCCA58CFF),
  ),
  'trial_discord': EnemyPainting(555 / 640, Offset(0.25, 0.14), 0.32),
  'trial_gossip': EnemyPainting(466 / 640, Offset(0.23, 0.18), 0.45),
  'trial_betrayal': EnemyPainting(
    287 / 640,
    Offset(0.22, 0.09),
    0.5,
    glow: Color(0xCCD08CFF),
  ),
  'trial_pride': EnemyPainting(327 / 640, Offset(0.53, 0.2), 0.55),
  'trial_doubt': EnemyPainting(
    408 / 640,
    Offset(0.37, 0.19),
    0.45,
    floats: true,
    glow: Color(0xCC7FD0FF),
  ),
  'trial_sleep': EnemyPainting(640 / 595, Offset(0.17, 0.29), 0.38),
  'trial_mist': EnemyPainting(
    292 / 640,
    Offset(0.36, 0.18),
    0.5,
    glow: Color(0xB39FFFD0),
  ),
  'trial_desert': EnemyPainting(398 / 640, Offset(0.33, 0.1), 0.48),
  'trial_forget': EnemyPainting(239 / 640, Offset(0.38, 0.08), 0.6),
};

String enemyAsset(String art) => 'assets/images/$art.png';

/// The drawn art is a 120 x 120 square: feet at 111, shadow centred at 112.
const _artSide = 120.0;
const _belowFeet = 9.0;

/// The picture in a [size] square, on the same ground line as the drawn art.
class BattleHeroPicture extends StatelessWidget {
  const BattleHeroPicture({super.key, required this.size, this.glow});

  final double size;

  /// A light around him.
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final equipped = AppScope.maybeOf(context)?.progress.equipped ?? const {};
    final layers = heroPaintingLayers(equipped);
    return SizedBox.square(
      dimension: size,
      child: _Standing.layers(
        layers,
        height: size,
        glow: glow,
        headroom: layers.first == heroBaseAsset ? _baseHeadroom : 1,
      ),
    );
  }
}

/// An enemy in a box [width] wide and [height] high: painted if there is a
/// picture of it, else its drawing in a square.
class EnemyPicture extends StatelessWidget {
  const EnemyPicture({
    super.key,
    required this.art,
    required this.width,
    required this.height,
  });

  final String art;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final painting = paintedEnemies[art];
    if (painting == null) return ArtView(art, size: height);
    return SizedBox(
      width: width,
      height: height,
      child: _Standing(
        enemyAsset(art),
        height: height,
        lift: painting.floats ? 0.08 : 0,
        glow: painting.glow,
      ),
    );
  }
}

/// A painted picture whose lowest point is on the ground line of a box
/// [height] high.
class _Standing extends StatelessWidget {
  _Standing(String asset, {required this.height, this.lift = 0, this.glow})
    : layers = [asset],
      headroom = 1;

  /// Pictures of one frame stacked back to front.
  const _Standing.layers(
    this.layers, {
    required this.height,
    this.glow,
    this.headroom = 1,
  }) : lift = 0;

  /// The frame's height over the figure's: the picture is scaled up by this
  /// from the feet.
  final double headroom;

  final List<String> layers;
  final double height;

  /// How far above the ground it hovers, as a part of [height].
  final double lift;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    Widget image(String asset) => Image.asset(
      asset,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    );
    final stacked = layers.length == 1
        ? image(layers.single)
        : Stack(
            fit: StackFit.expand,
            children: [for (final l in layers) image(l)],
          );
    final picture = headroom == 1
        ? stacked
        : Transform.scale(
            scale: headroom,
            alignment: Alignment.bottomCenter,
            child: stacked,
          );
    final glow = this.glow;
    return Padding(
      padding: EdgeInsets.only(bottom: height * (_belowFeet / _artSide + lift)),
      // Putting gear on or off fades the hero from one look to the next.
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        // Fill the box as the picture alone would, not centre it.
        layoutBuilder: (current, previous) =>
            Stack(fit: StackFit.expand, children: [...previous, ?current]),
        child: KeyedSubtree(
          key: ValueKey(layers.join('|')),
          child: _withGlow(picture, glow),
        ),
      ),
    );
  }

  Widget _withGlow(Widget picture, Color? glow) {
    return glow == null
        ? picture
        : Stack(
            fit: StackFit.expand,
            children: [
              // The same picture in one colour, blurred, behind itself.
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(glow, BlendMode.srcIn),
                  child: picture,
                ),
              ),
              picture,
            ],
          );
  }
}

/// A close-up of the hero's face that fills a circle [size] across. The caller
/// clips it.
class HeroFace extends StatelessWidget {
  const HeroFace({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      children: [
        // Three times as wide as the circle, moved so the face is in it.
        Positioned(
          left: -size * 49 / 36,
          top: -size * 9 / 36,
          width: size * 3,
          child: Image.asset(
            battleHeroAsset,
            fit: BoxFit.fitWidth,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      ],
    ),
  );
}

/// The shadow under a painted figure. It stays on the ground while the figure
/// moves.
class _GroundShadow extends CustomPainter {
  const _GroundShadow(this.spread);

  /// Width of the shadow as a part of the figure's box.
  final double spread;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height / _artSide;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, 112 * unit),
        width: size.width * spread,
        height: 10 * unit,
      ),
      Paint()..color = const Color(0x33000000),
    );
  }

  @override
  bool shouldRepaint(_GroundShadow old) => old.spread != spread;
}

/// Moves [child] with the fight. [turn] changes once for every turn played.
class LivingFigure extends StatefulWidget {
  const LivingFigure({
    super.key,
    required this.turn,
    required this.attacked,
    required this.struck,
    required this.defeated,
    required this.child,
    this.mirrored = false,
    this.answers = false,
    this.shadow = 68 / 120,
  });

  final int turn;

  /// Its blow did damage this turn.
  final bool attacked;

  /// It took damage this turn.
  final bool struck;
  final bool defeated;
  final Widget child;

  /// Faces left: lunges and falls the other way.
  final bool mirrored;

  /// Moves second: the enemy is struck first and strikes back.
  final bool answers;

  /// Width of the ground shadow as a part of the figure's box; 0 for a
  /// drawing, which has its own.
  final double shadow;

  @override
  State<LivingFigure> createState() => _LivingFigureState();
}

class _LivingFigureState extends State<LivingFigure>
    with TickerProviderStateMixin {
  /// A breath, then a rest. A movement that never stopped would redraw the
  /// screen for ever (and widget tests would never settle).
  static const _rest = Duration(milliseconds: 1200);

  /// The first blow of a turn lands in this part of the movement.
  static const _blow = 0.45;

  /// How far, in pixels, a figure steps back, lunges and is knocked back.
  static const _windUp = 10.0, _reach = 36.0, _knock = 16.0;

  late final AnimationController _breath =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1800),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _breatheLater();
      });
  late final AnimationController _action = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _fall = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  Timer? _timer;

  /// The phone asks for less motion.
  bool _still = false;

  @override
  void initState() {
    super.initState();
    if (widget.defeated) {
      _fall.value = 1;
    } else {
      _breatheLater();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
  }

  void _breatheLater() {
    _timer?.cancel();
    _timer = Timer(_rest, () {
      if (mounted && !widget.defeated && !_still) _breath.forward(from: 0);
    });
  }

  @override
  void didUpdateWidget(LivingFigure old) {
    super.didUpdateWidget(old);
    if (widget.turn == old.turn) return;
    if (widget.defeated) {
      _timer?.cancel();
      _breath.reset();
    }
    if (_still) {
      if (widget.defeated) _fall.value = 1;
      return;
    }
    final action = _action.forward(from: 0);
    if (widget.defeated) {
      action.whenComplete(() {
        if (mounted) _fall.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breath.dispose();
    _action.dispose();
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _GroundShadow(widget.shadow), child: _animated());

  Widget _animated() => AnimatedBuilder(
    animation: Listenable.merge([_breath, _action, _fall]),
    child: widget.child,
    builder: (context, child) {
      final t = _action.value;
      final acting = _action.isAnimating;
      // The player strikes first; the enemy answers in the second half.
      final lungeAt = widget.answers && widget.struck ? _blow : 0.0;
      final flinchAt = !widget.answers && widget.attacked ? _blow : 0.0;
      final flinchEnd = widget.answers && widget.attacked ? _blow : 1.0;
      var dx = 0.0;
      // Crouch before the jump, lean into the blow.
      var crouch = 0.0;
      var lean = 0.0;
      if (acting && widget.attacked && t >= lungeAt && t < lungeAt + _blow) {
        final u = (t - lungeAt) / _blow;
        if (u < 0.25) {
          // Wind-up: step back and bend the knees.
          final k = Curves.easeOut.transform(u / 0.25);
          dx = -_windUp * k;
          crouch = 0.05 * k;
        } else if (u < 0.45) {
          // The strike itself is quick.
          final k = Curves.easeOutCubic.transform((u - 0.25) / 0.2);
          dx = -_windUp + (_reach + _windUp) * k;
          crouch = 0.05 * (1 - k);
        } else {
          // Back to place, unhurried.
          dx =
              _reach * (1 - Curves.easeInOutCubic.transform((u - 0.45) / 0.55));
        }
        lean = 0.09 * dx / _reach;
      }
      var flash = 0.0;
      var squash = 0.0;
      if (acting && widget.struck && t > flinchAt && t < flinchEnd) {
        final k = (t - flinchAt) / (flinchEnd - flinchAt);
        // Knocked back at once, then wobbles to a stop like a spring.
        final push = k < 0.2
            ? Curves.easeOut.transform(k / 0.2)
            : 1 - Curves.easeInOut.transform((k - 0.2) / 0.8);
        dx += -_knock * push + 6 * sin(k * pi * 9) * pow(1 - k, 2);
        squash = 0.07 * pow(1 - k, 3);
        lean += -0.07 * push;
        flash = 0.6 * (1 - k);
      }
      final side = widget.mirrored ? -1.0 : 1.0;
      // Drops, hits the ground and bounces a little before it lies still.
      final fall = Curves.bounceOut.transform(_fall.value);
      final fade = Curves.easeIn.transform(_fall.value);

      // The same widgets are always in the tree, so the child keeps its state.
      return Opacity(
        opacity: 1 - 0.6 * fade,
        child: Transform.translate(
          key: const Key('hero-move'),
          offset: Offset(side * dx, 6 * fall),
          child: Transform.rotate(
            angle: side * (lean - 0.5 * fall),
            alignment: Alignment.bottomCenter,
            child: Transform.scale(
              key: const Key('hero-breath'),
              scaleX: 1 + squash,
              scaleY: 1 + 0.018 * sin(pi * _breath.value) - crouch - squash,
              alignment: Alignment.bottomCenter,
              child: ColorFiltered(
                key: const Key('hero-flash'),
                colorFilter: ColorFilter.mode(
                  Colors.red.withValues(alpha: flash),
                  BlendMode.srcATop,
                ),
                child: child,
              ),
            ),
          ),
        ),
      );
    },
  );
}
