// Shared components. Each mirrors a component or frame in the Figma file.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../game/board.dart';
import '../game/data.dart';
import '../game/letters.dart';
import 'home_art.dart' show homeBackdropAsset;
import 'svg_art.dart';
import 'theme.dart';

/// Sinks a little under the finger and comes back when let go. It only
/// listens, so taps still reach the child.
class Bouncy extends StatefulWidget {
  const Bouncy({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> with SingleTickerProviderStateMixin {
  /// 0 at rest, 1 fully pressed.
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 80),
    reverseDuration: const Duration(milliseconds: 180),
  );
  late final Animation<double> _scale = Tween(
    begin: 1.0,
    end: 0.96,
  ).animate(CurvedAnimation(parent: _press, curve: Curves.easeOut));

  bool get _moves => widget.enabled && !MediaQuery.disableAnimationsOf(context);

  void _down(PointerDownEvent _) {
    if (_moves) _press.forward();
  }

  // Always spring back: a quick tap lifts the finger before the press has
  // moved, and the press would otherwise finish and stay down.
  void _up(PointerEvent _) => _press.reverse();

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: ScaleTransition(scale: _scale, child: widget.child),
  );
}

/// Short phones get smaller tiles and buttons so the board still fits.
bool isCompact(BuildContext context) => MediaQuery.sizeOf(context).height < 720;

/// Full screen on the painted steppe, with 16 px side padding: frosted cream
/// glass in the light theme, dark glass in the dark.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.children, this.header});

  final Widget? header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => PaintedTheme(
    child: Builder(
      builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: context.colors.background,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const PaintedBackdrop(),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (header != null) ...[
                            header!,
                            const SizedBox(height: 10),
                          ],
                          ...children,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The painted steppe at dusk, washed so that cards and text read on it:
/// with warm light in the light theme, darkened in the dark.
class PaintedBackdrop extends StatelessWidget {
  const PaintedBackdrop({super.key});

  static const _night = [
    Color(0xF0070A1C),
    Color(0xA6070A1C),
    Color(0xA6070A1C),
    Color(0xF0070A1C),
  ];
  static const _day = [
    Color(0xF5F7EEDC),
    Color(0xA6F7EEDC),
    Color(0xA6F7EEDC),
    Color(0xF5F7EEDC),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      children: [
        // Zoomed so that the horses and the mountains are in view.
        Positioned(
          left: box.maxWidth * -0.23,
          top: box.maxHeight * -0.27,
          width: box.maxWidth * 1.93,
          height: box.maxHeight * 1.34,
          child: Image.asset(
            homeBackdropAsset,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: Theme.of(context).brightness == Brightness.dark
                    ? _night
                    : _day,
                stops: const [0, 0.25, 0.7, 1],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.gold,
    this.onArt = false,
  });

  final String title;
  final int? gold;

  /// On a picture: dark glass and light text in both themes.
  final bool onArt;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Semantics(
        button: true,
        label: 'Буцах',
        child: Bouncy(
          child: InkResponse(
            key: const Key('back'),
            onTap: () => Navigator.of(context).maybePop(),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: onArt
                  ? GameColors.dark.deep.withValues(alpha: 0.7)
                  : context.colors.deep,
              child: Icon(
                Icons.chevron_left,
                color: onArt ? GameColors.dark.onDeep : context.colors.onDeep,
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              textStyle(
                20,
                weight: FontWeight.w700,
                color: onArt
                    ? GameColors.dark.onBackground
                    : context.colors.onBackground,
              ).copyWith(
                shadows: onArt
                    ? const [Shadow(color: Colors.black, blurRadius: 6)]
                    : null,
              ),
        ),
      ),
      if (gold != null)
        GoldChip(gold!, onArt: onArt)
      else
        const SizedBox(width: 40),
    ],
  );
}

class GoldChip extends StatelessWidget {
  const GoldChip(this.value, {super.key, this.onArt = false});

  final int value;
  final bool onArt;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$value зоос',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: onArt
            ? GameColors.dark.deep.withValues(alpha: 0.7)
            : context.colors.deep,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: AppColors.gold,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.goldLight, width: 2),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$value',
            key: const Key('gold'),
            style: textStyle(
              15,
              weight: FontWeight.w700,
              color: onArt
                  ? GameColors.dark.deepAccent
                  : context.colors.deepAccent,
            ),
          ),
        ],
      ),
    ),
  );
}

enum ButtonKind {
  /// Red and gold, like «Тоглох»: the main thing to do.
  primary,

  /// Follows the theme: a panel with a gold edge.
  secondary,

  /// Polished gold, for a chosen tab or a reward.
  gold,

  /// Dark glass with a gold edge, for buttons over a painting.
  glass;

  ButtonLook look(GameColors theme) => switch (this) {
    ButtonKind.primary => const ButtonLook(
      fill: [Color(0xFFF0643A), Color(0xFFC93A1F), Color(0xFF8E2412)],
      ink: _cream,
      edge: AppColors.goldLight,
      edgeWidth: 2,
      glow: Color(0x59FF6A2A),
    ),
    ButtonKind.secondary => ButtonLook(
      fill: [theme.panel, theme.panel],
      ink: theme.text,
      edge: const Color(0xCCE9B44C),
    ),
    ButtonKind.gold => const ButtonLook(
      fill: [Color(0xFFFFE3A0), Color(0xFFF0BC55), Color(0xFFC98A2E)],
      ink: AppColors.ink,
      edge: Color(0xFF9C6422),
    ),
    ButtonKind.glass => const ButtonLook(
      fill: [Color(0xC70B0F22), Color(0xC70B0F22)],
      ink: _cream,
      edge: Color(0xCCE9B44C),
    ),
  };
}

const _cream = Color(0xFFFFF1D0);

/// How a button is painted: a top-to-bottom fill, its label colour and edge.
class ButtonLook {
  const ButtonLook({
    required this.fill,
    required this.ink,
    required this.edge,
    this.edgeWidth = 1.5,
    this.glow,
  });

  final List<Color> fill;
  final Color ink;
  final Color edge;
  final double edgeWidth;
  final Color? glow;
}

/// Every disabled button looks the same: flat and quiet.
(Color, Color, Color) disabledButtonColors(GameColors theme) => (
  theme.panelAlt,
  theme.textMuted,
  theme.panelBorder.withValues(alpha: 0.45),
);

class GameButton extends StatelessWidget {
  const GameButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.height = 52,
    this.fontSize = 16,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(14);
    final ButtonLook look;
    if (enabled) {
      look = kind.look(context.colors);
    } else {
      final (face, ink, edge) = disabledButtonColors(context.colors);
      look = ButtonLook(fill: [face, face], ink: ink, edge: edge);
    }
    return Semantics(
      button: true,
      enabled: enabled,
      child: Bouncy(
        enabled: enabled,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: look.fill,
            ),
            boxShadow: [
              if (look.glow case final glow?)
                BoxShadow(color: glow, blurRadius: 14),
              if (enabled)
                const BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onPressed,
              child: Container(
                height: height,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: look.edge, width: look.edgeWidth),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: textStyle(
                      fontSize,
                      weight: FontWeight.w800,
                      color: look.ink,
                    ),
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

class LetterTile extends StatelessWidget {
  const LetterTile(
    this.letter, {
    super.key,
    this.size = 64,
    this.golden = false,
    this.used = false,
    this.cursed = false,
    this.onTap,
  });

  final String letter;
  final double size;
  final bool golden;

  /// Already part of the word being built.
  final bool used;

  /// Locked by the enemy for this turn.
  final bool cursed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final rare = rareLetters.contains(letter);
    final bonus = (rare ? 15 : 0) + (golden ? 15 : 0);
    final (face, edge) = cursed
        ? (AppColors.cursed, AppColors.ink)
        : used
        ? (context.colors.panelAlt, AppColors.disabled)
        : golden
        ? (AppColors.goldLight, AppColors.gold)
        : rare
        ? (AppColors.rare, AppColors.red)
        : (AppColors.tile, AppColors.tileEdge);
    final radius = BorderRadius.circular(size * 0.22);
    return Semantics(
      button: onTap != null,
      label: [
        letter,
        if (golden) 'алтан',
        if (rare) 'ховор',
        if (used) 'сонгосон',
        if (cursed) 'хараагдсан',
      ].join(', '),
      excludeSemantics: true,
      child: Bouncy(
        enabled: onTap != null && !cursed,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            padding: EdgeInsets.only(
              bottom: size * 0.08,
              left: 1.5,
              right: 1.5,
              top: 1.5,
            ),
            decoration: BoxDecoration(color: edge, borderRadius: radius),
            child: DecoratedBox(
              decoration: BoxDecoration(color: face, borderRadius: radius),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (!used)
                    Text(
                      letter,
                      textScaler: TextScaler.noScaling,
                      style: textStyle(
                        size * 0.47,
                        weight: FontWeight.w900,
                        color: cursed ? AppColors.white : AppColors.ink,
                        height: 1,
                      ),
                    ),
                  if (cursed)
                    Positioned(
                      top: 2,
                      right: 3,
                      child: Icon(
                        Icons.lock,
                        size: size * 0.2,
                        color: AppColors.goldLight,
                      ),
                    ),
                  if (!used && !cursed && bonus > 0)
                    Positioned(
                      top: 2,
                      right: 4,
                      child: Text(
                        '+$bonus',
                        textScaler: TextScaler.noScaling,
                        style: textStyle(
                          size * 0.16,
                          weight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two rows of five tiles.
class TileRack extends StatelessWidget {
  const TileRack({
    super.key,
    required this.tiles,
    required this.picks,
    required this.onTap,
    this.cursed = const {},
  });

  final List<Tile> tiles;
  final List<int> picks;
  final Set<int> cursed;
  final void Function(int index) onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 8.0;
      final size = min(
        isCompact(context) ? 50.0 : 64.0,
        (constraints.maxWidth - gap * 4) / 5,
      );
      return Column(
        children: [
          for (var row = 0; row < 2; row++) ...[
            if (row > 0) const SizedBox(height: gap),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = row * 5; i < row * 5 + 5; i++) ...[
                  if (i % 5 > 0) const SizedBox(width: gap),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutBack,
                      ),
                      child: child,
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(tiles[i].id),
                      child: LetterTile(
                        tiles[i].letter,
                        key: Key('tile-$i'),
                        size: size,
                        golden: tiles[i].golden,
                        used: picks.contains(i),
                        cursed: cursed.contains(i),
                        onTap: () => onTap(i),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      );
    },
  );
}

/// The word being built, with a preview line underneath.
class WordBar extends StatelessWidget {
  const WordBar({
    super.key,
    required this.tiles,
    required this.picks,
    required this.caption,
    required this.onRemove,
    this.captionColor,
  });

  final List<Tile> tiles;
  final List<int> picks;
  final String caption;
  final Color? captionColor;
  final void Function(int index) onRemove;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(isCompact(context) ? 4 : 8),
    decoration: BoxDecoration(
      color: context.colors.panel,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: context.colors.panelBorder, width: 2),
    ),
    child: Column(
      children: [
        SizedBox(
          height: isCompact(context) ? 34 : 42,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: picks.isEmpty
                ? Text(
                    'Үсэг дарж үг эвлүүл',
                    style: textStyle(15, color: context.colors.textMuted),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (n, i) in picks.indexed) ...[
                        if (n > 0) const SizedBox(width: 5),
                        LetterTile(
                          tiles[i].letter,
                          key: Key('picked-$n'),
                          size: 42,
                          golden: tiles[i].golden,
                          onTap: () => onRemove(i),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 18,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              caption,
              key: const Key('caption'),
              style: textStyle(
                13,
                weight: FontWeight.w700,
                color: captionColor ?? context.colors.danger,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class MeterBar extends StatelessWidget {
  const MeterBar({
    super.key,
    required this.value,
    required this.max,
    required this.color,
  });

  final int value;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(7),
    child: SizedBox(
      width: double.infinity,
      height: 14,
      child: ColoredBox(
        color: AppColors.inkSoft,
        child: AnimatedFractionallySizedBox(
          duration: const Duration(milliseconds: 400),
          alignment: Alignment.centerLeft,
          widthFactor: (value / max).clamp(0.0, 1.0),
          heightFactor: 1,
          child: ColoredBox(color: color),
        ),
      ),
    ),
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.text, this.color, {super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: textStyle(10, weight: FontWeight.w700, color: AppColors.white),
    ),
  );
}

/// A card on the screen background.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.color,
    this.border,
    this.borderWidth = 1.5,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final Color? color;
  final Color? border;
  final double borderWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? context.colors.panel,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: border ?? context.colors.panelBorder,
        width: borderWidth,
      ),
    ),
    child: child,
  );
}

/// The hero as currently equipped.
class HeroView extends StatelessWidget {
  const HeroView({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return ArtView.layered(
      state.heroLayers(state.progress.equipped.values.map(itemById)),
      size: size,
    );
  }
}

/// A result card shown over the board once a step is done.
class StepDoneCard extends StatelessWidget {
  const StepDoneCard({
    super.key,
    required this.title,
    required this.message,
    required this.button,
    required this.onContinue,
  });

  final String title;
  final String message;
  final String button;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => Panel(
    border: AppColors.gold,
    borderWidth: 4,
    padding: const EdgeInsets.all(18),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: textStyle(24, weight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: textStyle(15, color: context.colors.textMuted),
        ),
        const SizedBox(height: 16),
        GameButton(button, key: const Key('continue'), onPressed: onContinue),
      ],
    ),
  );
}
