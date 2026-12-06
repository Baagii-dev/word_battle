// Figma screen «03 Тулаан».
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_state.dart';
import '../../feedback.dart';
import '../../game/battle.dart';
import '../../game/models.dart';
import '../battle_hero.dart';
import '../scenes.dart';
import '../svg_art.dart';
import '../theme.dart';
import '../widgets.dart';

class BattleView extends StatefulWidget {
  const BattleView({
    super.key,
    required this.title,
    required this.battle,
    required this.scene,
    required this.onDone,
  });

  final String title;
  final Battle battle;
  final Scene scene;

  /// Called once the player leaves the finished battle.
  final VoidCallback onDone;

  @override
  State<BattleView> createState() => _BattleViewState();
}

class _BattleViewState extends State<BattleView> {
  final List<int> _picks = [];
  bool _swapping = false;
  String? _error;
  late String _message = widget.battle.enemy.rule == WordRule.any
      ? '${widget.battle.enemy.name}: «${widget.battle.enemy.greeting}»'
      : widget.battle.enemy.rule.description;
  TurnReport? _report;

  /// Counts accepted turns so the damage popups replay.
  int _turns = 0;

  Battle get battle => widget.battle;

  void _tapTile(int index) {
    if (battle.isOver) return;
    if (_swapping) {
      _apply(battle.swap(index));
      return;
    }
    if (battle.cursed.contains(index)) {
      setState(() => _error = 'Хараагдсан үсгийг энэ ээлжинд ашиглахгүй');
      return;
    }
    setState(() {
      _error = null;
      _picks.contains(index) ? _picks.remove(index) : _picks.add(index);
    });
  }

  void _apply(TurnReport report) {
    playFeedback(
      AppScope.of(context).progress,
      !report.accepted
          ? Sfx.invalid
          : switch (battle.outcome) {
              BattleOutcome.victory => Sfx.victory,
              BattleOutcome.defeat => Sfx.defeat,
              BattleOutcome.ongoing => report.taken > 0 ? Sfx.hurt : Sfx.hit,
            },
    );
    setState(() {
      _swapping = false;
      if (report.accepted) {
        _picks.clear();
        _error = null;
        _report = report;
        _message = report.messages.join(' · ');
        _turns++;
      } else {
        _error = report.error;
      }
    });
  }

  void _toggleSwap() => setState(() {
    _swapping = !_swapping;
    _picks.clear();
    _error = null;
  });

  (String, Color) get _caption {
    final colors = context.colors;
    if (_error != null) return (_error!, colors.danger);
    if (_swapping) return ('Солих үсгээ дарна уу', colors.info);
    final power = battle.preview(_picks);
    if (power == null) {
      return (
        _picks.isEmpty ? 'Дор хаяж 3 үсэг' : battle.wordAt(_picks),
        colors.textMuted,
      );
    }
    return (
      [
        '${power.damage} гэмтэл',
        if (power.effect != Effect.none) power.effect.label,
        if (power.weakHit) 'Сул тал!',
        if (power.resisted) 'Тэсвэртэй',
        if (power.repeated) 'Давтсан',
        if (power.heal > 0) '+${power.heal} амь',
        if (power.shield > 0) '+${power.shield} бамбай',
      ].join(' · '),
      colors.danger,
    );
  }

  @override
  // Glass under the picture, light or dark with the theme.
  Widget build(BuildContext context) =>
      PaintedTheme(child: Builder(builder: _build));

  Widget _build(BuildContext context) {
    final (caption, captionColor) = _caption;
    final over = battle.isOver;
    final compact = isCompact(context);
    final gap = SizedBox(height: compact ? 5 : 8);
    final small = compact ? 40.0 : 46.0;
    // Keeps the screen's parts in a phone-wide column on tablets.
    Widget column(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: child,
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The title lies on the picture, which is dark at the top.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Backdrop(scene: widget.scene),
                  SafeArea(
                    bottom: false,
                    child: column(
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ScreenHeader(
                              title: widget.title,
                              gold: battle.gold,
                              onArt: true,
                            ),
                            gap,
                            Expanded(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  _Arena(
                                    battle: battle,
                                    report: _report,
                                    turn: _turns,
                                  ),
                                  if (over)
                                    Center(
                                      child: SingleChildScrollView(
                                        child: _outcomeCard(),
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
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.background,
                border: const Border(
                  top: BorderSide(color: AppColors.gold, width: 3),
                ),
              ),
              child: SafeArea(
                top: false,
                child: column(
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      compact ? 5 : 6,
                      16,
                      compact ? 6 : 10,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!compact) ...[
                          const SizedBox(
                            height: 10,
                            child: CustomPaint(painter: _KheePainter()),
                          ),
                          gap,
                        ],
                        Container(
                          height: compact ? 40 : 46,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: context.colors.deep,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _message,
                              key: const Key('message'),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: textStyle(
                                compact ? 11 : 12,
                                weight: FontWeight.w500,
                                color: context.colors.onDeep,
                              ),
                            ),
                          ),
                        ),
                        gap,
                        WordBar(
                          tiles: battle.board,
                          picks: _picks,
                          caption: caption,
                          captionColor: captionColor,
                          onRemove: _tapTile,
                        ),
                        gap,
                        TileRack(
                          tiles: battle.board,
                          picks: _picks,
                          cursed: battle.cursed,
                          onTap: _tapTile,
                        ),
                        gap,
                        Row(
                          children: [
                            Expanded(
                              child: _Tool(
                                'Арилгах',
                                key: const Key('clear'),
                                icon: Icons.backspace_outlined,
                                height: small,
                                onPressed: over || _picks.isEmpty
                                    ? null
                                    : () => setState(() {
                                        _picks.clear();
                                        _error = null;
                                      }),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _Tool(
                                battle.shufflePrice > 0
                                    ? 'Холих · ${battle.shufflePrice}'
                                    : 'Холих · үнэгүй',
                                key: const Key('shuffle'),
                                icon: Icons.shuffle,
                                height: small,
                                onPressed: over
                                    ? null
                                    : () => _apply(battle.shuffle()),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _Tool(
                                _swapping ? 'Болих' : 'Солих · $swapCost',
                                key: const Key('swap'),
                                icon: Icons.swap_horiz,
                                selected: _swapping,
                                height: small,
                                onPressed: battle.canSwap ? _toggleSwap : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _Tool(
                                'Санамж · ${battle.hintsLeft}',
                                key: const Key('hint-button'),
                                icon: Icons.lightbulb_outline,
                                height: small,
                                onPressed: over || battle.hintsLeft == 0
                                    ? null
                                    : () {
                                        _picks.clear();
                                        _apply(battle.hint());
                                      },
                              ),
                            ),
                          ],
                        ),
                        gap,
                        _StrikeButton(
                          key: const Key('attack'),
                          height: compact ? 44 : 54,
                          onPressed: over || _picks.isEmpty
                              ? null
                              : () => _apply(battle.submit(List.of(_picks))),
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

  Widget _outcomeCard() => battle.outcome == BattleOutcome.victory
      ? StepDoneCard(
          title: 'Ялалт!',
          message: '${battle.enemy.name} ялагдлаа.',
          button: 'Үргэлжлүүлэх',
          onContinue: widget.onDone,
        )
      : StepDoneCard(
          title: 'Ялагдлаа',
          message: '${battle.enemy.name} чамайг дийллээ.',
          button: 'Үргэлжлүүлэх',
          onContinue: widget.onDone,
        );
}

/// Room needed by the health cards, badges and a readable pair of fighters.
const _minArenaHeight = 250.0;

/// Dark glass and light text, readable on any picture.
const _glass = Color(0xC70B0F22);
const _cream = Color(0xFFFFF1D0);
const _creamMuted = Color(0xFFCDBB90);

/// The painted setting of the battle, dark at the top for the title.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.scene});

  final Scene scene;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      SceneBackdrop(scene),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [Color(0xB305081A), Color(0x0005081A)],
          ),
        ),
      ),
    ],
  );
}

class _Arena extends StatelessWidget {
  const _Arena({
    required this.battle,
    required this.report,
    required this.turn,
  });

  final Battle battle;
  final TurnReport? report;
  final int turn;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, area) => FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: area.maxWidth,
        height: max(area.maxHeight, _minArenaHeight),
        child: _content(context, battle.enemy),
      ),
    ),
  );

  Widget _content(BuildContext context, Enemy enemy) => Column(
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _HealthCard(
              name: 'Баатар',
              portrait: const _Portrait.hero(),
              hp: battle.heroHp,
              maxHp: battle.stats.maxHp,
              color: AppColors.green,
              badges: [
                if (battle.heroShield > 0)
                  StatusBadge('Бамбай ${battle.heroShield}', AppColors.shield),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _HealthCard(
              name: enemy.name,
              portrait: _Portrait.enemy(enemy.art),
              hp: battle.enemyHp,
              maxHp: enemy.maxHp,
              color: AppColors.red,
              badges: [
                StatusBadge('Сул: ${enemy.weakness.label}', AppColors.red),
                if (enemy.resistance != Effect.none)
                  StatusBadge(
                    'Тэсвэр: ${enemy.resistance.label}',
                    AppColors.blue,
                  ),
                if (battle.enemyShield > 0)
                  StatusBadge('Бамбай ${battle.enemyShield}', AppColors.shield),
                if (battle.burn > 0)
                  StatusBadge('Түлэгдэлт ${battle.burn}', AppColors.red),
                if (battle.poison > 0)
                  StatusBadge('Хор ${battle.poison}', AppColors.green),
                if (battle.frozen) const StatusBadge('Хөлдсөн', AppColors.blue),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xDB3A0E0A),
            border: Border.all(color: const Color(0xE6FF7A55), width: 1.5),
            borderRadius: BorderRadius.circular(18),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              battle.isOver
                  ? 'Тулаан дууслаа'
                  : 'Дараагийн үйлдэл: ${battle.intent.label}',
              key: const Key('intent'),
              style: textStyle(
                12,
                weight: FontWeight.w700,
                color: const Color(0xFFFFD9CC),
              ),
            ),
          ),
        ),
      ),
      if (enemy.rule != WordRule.any) ...[
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: StatusBadge(enemy.rule.description, AppColors.ink),
        ),
      ],
      Expanded(child: _fighters(enemy)),
    ],
  );

  Widget _fighters(Enemy enemy) => LayoutBuilder(
    builder: (context, box) {
      final height = [
        box.maxHeight,
        box.maxWidth * 0.55,
        240.0,
      ].reduce(min).clamp(0.0, 240.0);
      final painting = paintedEnemies[enemy.art];
      final painted = painting != null;
      // Room for the widest painting; a drawing is a square.
      final width = painted
          ? min(box.maxWidth - height * 0.45, height * 1.4)
          : min(height * 0.85, 190.0);
      final dealt = report?.dealt ?? 0;
      final taken = report?.taken ?? 0;
      // A little smaller than what he fights.
      final hero = height * 0.9;
      return _Shake(
        turn: turn,
        // The hero is hurt after his own blow, if he struck one.
        at: dealt > 0 ? 0.5 : 0.05,
        strength: taken > 0 ? 6 : 0,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The hero's square is mostly air beside him: let it hang over the
            // edge. Outside the keyed popup, so that the figures are not rebuilt
            // every turn and can move from one to the next.
            Positioned(
              left: -hero * 0.18,
              bottom: 0,
              child: LivingFigure(
                turn: turn,
                attacked: dealt > 0,
                struck: taken > 0,
                defeated: battle.outcome == BattleOutcome.defeat,
                child: _Popup(
                  key: ValueKey('hero-$turn'),
                  amount: taken,
                  // The enemy answers after the hero's own blow.
                  delayed: dealt > 0,
                  hurt: true,
                  child: BattleHeroPicture(size: hero),
                ),
              ),
            ),
            Positioned(
              right: painted ? -6 : 4,
              bottom: 0,
              child: LivingFigure(
                turn: turn,
                attacked: taken > 0,
                struck: dealt > 0,
                defeated: battle.outcome == BattleOutcome.victory,
                mirrored: true,
                answers: true,
                // As wide as the figure inside its box.
                shadow: painting == null
                    ? 0
                    : 0.75 *
                          min(width, height * 0.92 * painting.aspect) /
                          width,
                child: _Popup(
                  key: ValueKey('enemy-$turn'),
                  amount: dealt,
                  child: EnemyPicture(
                    art: enemy.art,
                    width: width,
                    height: painted ? height : width,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Shakes what it holds for a moment each turn the hero is hurt, so that a
/// heavy blow is felt. It keeps its child, so the figures keep moving.
class _Shake extends StatefulWidget {
  const _Shake({
    required this.turn,
    required this.at,
    required this.strength,
    required this.child,
  });

  final int turn;

  /// When in the turn's movement the blow lands, from 0 to 1.
  final double at;

  /// Pixels; 0 keeps still.
  final double strength;
  final Widget child;

  @override
  State<_Shake> createState() => _ShakeState();
}

class _ShakeState extends State<_Shake> with SingleTickerProviderStateMixin {
  /// As long as the figures' own movement, so the shake lands with the blow.
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didUpdateWidget(_Shake old) {
    super.didUpdateWidget(old);
    if (widget.turn != old.turn &&
        widget.strength > 0 &&
        !MediaQuery.disableAnimationsOf(context)) {
      _time.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _time,
    child: widget.child,
    builder: (context, child) {
      final k = (_time.value - widget.at) / 0.3;
      final shaking = _time.isAnimating && k > 0 && k < 1;
      final fade = shaking ? pow(1 - k, 2).toDouble() : 0.0;
      // Always the same Transform, so the figures below keep their state.
      return Transform.translate(
        offset: Offset(
          widget.strength * sin(k * pi * 7) * fade,
          widget.strength * 0.5 * cos(k * pi * 5) * fade,
        ),
        child: child,
      );
    },
  );
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({
    required this.name,
    required this.portrait,
    required this.hp,
    required this.maxHp,
    required this.color,
    required this.badges,
  });

  final String name;
  final Widget portrait;
  final int hp;
  final int maxHp;
  final Color color;
  final List<Widget> badges;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: _glass,
      border: Border.all(color: const Color(0xB3E9B44C)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            portrait,
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle(
                      12,
                      weight: FontWeight.w700,
                      color: _cream,
                    ),
                  ),
                  const SizedBox(height: 3),
                  MeterBar(value: hp, max: maxHp, color: color),
                  const SizedBox(height: 2),
                  Text(
                    '$hp / $maxHp',
                    style: textStyle(
                      11,
                      weight: FontWeight.w500,
                      color: _creamMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (badges.isNotEmpty) ...[
          const SizedBox(height: 3),
          Wrap(spacing: 4, runSpacing: 4, children: badges),
        ],
      ],
    ),
  );
}

/// A round close-up for a health card.
class _Portrait extends StatelessWidget {
  const _Portrait.hero() : art = null;
  const _Portrait.enemy(String this.art);

  final String? art;

  static const _side = 36.0;

  /// A painted picture [width] wide, moved so that the face is in the circle.
  Widget _face(String asset, double width, Offset at) => Stack(
    children: [
      Positioned(
        left: at.dx,
        top: at.dy,
        width: width,
        child: Image.asset(
          asset,
          fit: BoxFit.fitWidth,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    ],
  );

  /// The enemy's picture, enlarged until its face fills the circle.
  Widget _painted(String art, EnemyPainting painting) {
    final width = _side / painting.span;
    return _face(
      enemyAsset(art),
      width,
      Offset(
        _side / 2 - painting.face.dx * width,
        _side / 2 - painting.face.dy * width / painting.aspect,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final art = this.art;
    final painting = paintedEnemies[art];
    return Container(
      width: _side,
      height: _side,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF1B2447),
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.gold, width: 2),
      ),
      child: art == null
          ? const HeroFace(size: _side)
          : painting != null
          ? _painted(art, painting)
          : Center(child: ArtView(art, size: _side - 4)),
    );
  }
}

/// Floats the damage number once over the figure that took it.
class _Popup extends StatelessWidget {
  const _Popup({
    super.key,
    required this.amount,
    required this.child,
    this.hurt = false,
    this.delayed = false,
  });

  final int amount;
  final Widget child;

  /// Damage to the player, not by them.
  final bool hurt;

  /// Shows the number only once the other side has struck back.
  final bool delayed;

  /// A blow this strong earns a word of praise.
  static const _great = 100;

  @override
  Widget build(BuildContext context) {
    if (amount <= 0) return child;
    final wait = delayed ? 0.34 : 0.0;
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1200),
      builder: (context, t, child) {
        final p = (t - wait) / (1 - wait);
        final big = !hurt && amount >= _great;
        // A ring of light where the blow lands, gone in a blink.
        final burst = (p / 0.3).clamp(0.0, 1.0);
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            child!,
            if (!still && p > 0 && burst < 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Opacity(
                      opacity: 1 - burst,
                      child: Container(
                        width: 30 + (big ? 140 : 100) * burst,
                        height: 30 + (big ? 140 : 100) * burst,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: hurt
                                ? const Color(0xFFFF8A6A)
                                : AppColors.goldLight,
                            width: 6 * (1 - burst) + 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (p > 0 && p < 1)
              Positioned(
                // Jumps up fast, then drifts.
                top: 24 - 48 * Curves.easeOutCubic.transform(p),
                child: Opacity(
                  opacity: p < 0.6 ? 1 : (1 - p) / 0.4,
                  child: Transform.scale(
                    // Pops in a size too big, then settles.
                    scale: still
                        ? 1
                        : Curves.elasticOut.transform(min(1, p / 0.35)),
                    child: Column(
                      children: [
                        _Glow(
                          '−$amount',
                          size: big ? 44 : 32,
                          color: hurt
                              ? const Color(0xFFFF8A6A)
                              : AppColors.goldLight,
                        ),
                        if (big)
                          const _Glow('Гайхалтай!', size: 15, color: _cream),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: child,
    );
  }
}

/// Heavy text with a dark edge, readable on a picture.
class _Glow extends StatelessWidget {
  const _Glow(this.text, {required this.size, required this.color});

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    softWrap: false,
    style: textStyle(size, weight: FontWeight.w900, color: color).copyWith(
      shadows: const [
        Shadow(color: Color(0xFF3A1004), offset: Offset(2, 2)),
        Shadow(color: Color(0xFF3A1004), offset: Offset(-2, 2)),
        Shadow(color: Color(0xFF3A1004), offset: Offset(2, -2)),
        Shadow(color: Color(0xFF3A1004), offset: Offset(-2, -2)),
        Shadow(color: Color(0xCCFF7A1E), blurRadius: 18),
      ],
    ),
  );
}

/// One of the four helpers under the letters: an icon over its name.
class _Tool extends StatelessWidget {
  const _Tool(
    this.label, {
    super.key,
    required this.icon,
    required this.height,
    required this.onPressed,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final double height;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final colors = context.colors;
    final (ink, mark) = selected
        ? (AppColors.ink, AppColors.ink)
        : enabled
        ? (colors.text, colors.deepAccent)
        : (AppColors.disabled, AppColors.disabled);
    return Semantics(
      button: true,
      enabled: enabled,
      child: Bouncy(
        enabled: enabled,
        child: Material(
          color: selected ? AppColors.gold : colors.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: enabled ? AppColors.gold : colors.panelBorder,
              width: 1.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: mark),
                    const SizedBox(height: 1),
                    Text(
                      label,
                      style: textStyle(11, weight: FontWeight.w800, color: ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StrikeButton extends StatelessWidget {
  const _StrikeButton({
    super.key,
    required this.height,
    required this.onPressed,
  });

  final double height;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(16);
    final (offFace, offInk, offEdge) = disabledButtonColors(context.colors);
    return Semantics(
      button: true,
      enabled: enabled,
      child: Bouncy(
        enabled: enabled,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            color: enabled ? null : offFace,
            gradient: enabled
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFF0643A),
                      Color(0xFFC93A1F),
                      Color(0xFF8E2412),
                    ],
                    stops: [0, 0.55, 1],
                  )
                : null,
            boxShadow: enabled
                ? const [BoxShadow(color: Color(0x80FF6A2A), blurRadius: 16)]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onPressed,
              child: Container(
                height: height,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: enabled ? AppColors.goldLight : offEdge,
                    width: enabled ? 2 : 1.5,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'ЦОХИХ',
                    style: textStyle(
                      19,
                      weight: FontWeight.w900,
                      color: enabled ? _cream : offInk,
                    ).copyWith(letterSpacing: 2),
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

/// A band of алхан хээ along the top of the letter panel.
class _KheePainter extends CustomPainter {
  const _KheePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xB3C9973A);
    const step = 23.0;
    final count = (size.width / step).floor();
    final start = (size.width - count * step + 7) / 2;
    for (var i = 0; i < count; i++) {
      final x = start + i * step;
      canvas.drawPath(
        Path()
          ..moveTo(x, 10)
          ..lineTo(x, 0)
          ..lineTo(x + 16, 0)
          ..lineTo(x + 16, 7)
          ..lineTo(x + 7, 7)
          ..lineTo(x + 7, 4)
          ..lineTo(x + 11, 4),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_KheePainter oldDelegate) => false;
}
