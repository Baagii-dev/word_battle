// Figma screen «03 Тулаан».
import 'dart:math';

import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../feedback.dart';
import '../../game/battle.dart';
import '../../game/models.dart';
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
  Widget build(BuildContext context) {
    final (caption, captionColor) = _caption;
    final over = battle.isOver;
    final compact = isCompact(context);
    final gap = SizedBox(height: compact ? 5 : 8);
    final small = compact ? 38.0 : 44.0;
    return GameScreen(
      header: ScreenHeader(title: widget.title, gold: battle.gold),
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _Arena(
                battle: battle,
                scene: widget.scene,
                report: _report,
                turn: _turns,
              ),
              if (over)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SingleChildScrollView(child: _outcomeCard()),
                  ),
                ),
            ],
          ),
        ),
        gap,
        Container(
          height: compact ? 40 : 52,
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
              child: GameButton(
                'Арилгах',
                key: const Key('clear'),
                kind: ButtonKind.secondary,
                height: small,
                fontSize: 13,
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
              child: GameButton(
                battle.shufflePrice > 0
                    ? 'Холих · ${battle.shufflePrice}'
                    : 'Холих · үнэгүй',
                key: const Key('shuffle'),
                kind: ButtonKind.secondary,
                height: small,
                fontSize: 13,
                onPressed: over ? null : () => _apply(battle.shuffle()),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GameButton(
                _swapping ? 'Болих' : 'Солих · $swapCost',
                key: const Key('swap'),
                kind: _swapping ? ButtonKind.gold : ButtonKind.secondary,
                height: small,
                fontSize: 13,
                onPressed: battle.canSwap ? _toggleSwap : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GameButton(
                'Санамж · ${battle.hintsLeft}',
                key: const Key('hint-button'),
                kind: ButtonKind.secondary,
                height: small,
                fontSize: 13,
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
        GameButton(
          'Цохих',
          key: const Key('attack'),
          height: compact ? 44 : 52,
          onPressed: over || _picks.isEmpty
              ? null
              : () => _apply(battle.submit(List.of(_picks))),
        ),
      ],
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

class _Arena extends StatelessWidget {
  const _Arena({
    required this.battle,
    required this.scene,
    required this.report,
    required this.turn,
  });

  final Battle battle;
  final Scene scene;
  final TurnReport? report;
  final int turn;

  @override
  Widget build(BuildContext context) {
    final enemy = battle.enemy;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SceneView(
        sceneArt(context, scene),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: LayoutBuilder(
            builder: (context, area) => FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: area.maxWidth,
                height: max(area.maxHeight, _minArenaHeight),
                child: _content(context, enemy),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Enemy enemy) => Column(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: context.colors.deep,
          borderRadius: BorderRadius.circular(20),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            battle.isOver
                ? 'Тулаан дууслаа'
                : 'Дараагийн үйлдэл: ${battle.intent.label}',
            key: const Key('intent'),
            style: textStyle(
              13,
              weight: FontWeight.w700,
              color: context.colors.deepAccent,
            ),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Fighter(
              name: 'Баатар',
              hp: battle.heroHp,
              maxHp: battle.stats.maxHp,
              color: AppColors.green,
              badges: [
                if (battle.heroShield > 0)
                  StatusBadge('Бамбай ${battle.heroShield}', AppColors.shield),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Fighter(
              name: enemy.name,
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
      if (enemy.rule != WordRule.any) ...[
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: StatusBadge(enemy.rule.description, AppColors.ink),
        ),
      ],
      Expanded(
        child: LayoutBuilder(
          builder: (context, box) {
            final size = [
              box.maxHeight,
              box.maxWidth / 2 - 4,
              150.0,
            ].reduce((a, b) => a < b ? a : b).clamp(0.0, 150.0);
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _Popup(
                  key: ValueKey('hero-$turn'),
                  amount: report?.taken ?? 0,
                  child: HeroView(size: size),
                ),
                _Popup(
                  key: ValueKey('enemy-$turn'),
                  amount: report?.dealt ?? 0,
                  child: ArtView(enemy.art, size: size),
                ),
              ],
            );
          },
        ),
      ),
    ],
  );
}

class _Fighter extends StatelessWidget {
  const _Fighter({
    required this.name,
    required this.hp,
    required this.maxHp,
    required this.color,
    required this.badges,
  });

  final String name;
  final int hp;
  final int maxHp;
  final Color color;
  final List<Widget> badges;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: context.colors.panel,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyle(13, weight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        MeterBar(value: hp, max: maxHp, color: color),
        const SizedBox(height: 3),
        Text(
          '$hp / $maxHp',
          style: textStyle(
            11,
            weight: FontWeight.w500,
            color: context.colors.textMuted,
          ),
        ),
        if (badges.isNotEmpty) ...[
          const SizedBox(height: 3),
          Wrap(spacing: 4, runSpacing: 4, children: badges),
        ],
      ],
    ),
  );
}

/// Shakes the fighter and floats the damage number once.
class _Popup extends StatelessWidget {
  const _Popup({super.key, required this.amount, required this.child});

  final int amount;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (amount <= 0) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, t, child) {
        final shake = t < 0.4
            ? 6 * (1 - t / 0.4) * ((t * 20).floor().isEven ? 1 : -1)
            : 0.0;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Transform.translate(
              offset: Offset(shake.toDouble(), 0),
              child: child,
            ),
            if (t < 1)
              Positioned(
                top: 20 - 40 * t,
                child: Opacity(
                  opacity: 1 - t,
                  child: Text(
                    '−$amount',
                    style: textStyle(
                      28,
                      weight: FontWeight.w900,
                      color: context.colors.danger,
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
