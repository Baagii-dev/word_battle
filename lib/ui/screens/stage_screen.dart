// Walks through the steps of one stage, then shows the result.
import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../game/battle.dart';
import '../../game/board.dart';
import '../../game/models.dart';
import '../../game/obstacle_run.dart';
import '../../game/progress.dart';
import '../obstacle_art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'battle_view.dart';
import 'obstacle_view.dart';
import 'result_screen.dart';
import 'story_view.dart';

class StageScreen extends StatefulWidget {
  const StageScreen({super.key, required this.stage, this.skipIntro = false});

  final Stage stage;

  /// A retry goes straight to the path.
  final bool skipIntro;

  @override
  State<StageScreen> createState() => _StageScreenState();
}

class _StageScreenState extends State<StageScreen> {
  late final AppState _state = AppScope.of(context);
  late final StageRun _run = StageRun(widget.stage, _state.progress);
  late final BoardDealer _dealer = BoardDealer(
    _state.dictionary,
    _state.random,
  );
  Widget? _view;

  /// Set once the stage is won and saved; only the closing pages remain.
  StageReward? _reward;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // This step's picture and the next; later ones as the path advances.
    _fetchPainting(_run.stepIndex);
    _fetchPainting(_run.stepIndex + 1);
  }

  /// Reads an obstacle's picture ahead of the screen that shows it.
  void _fetchPainting(int step) {
    final painting = obstaclePainting(widget.stage.id, step);
    if (painting != null) precacheImage(AssetImage(painting), context);
  }

  Widget _intro() => StoryView(
    key: const ValueKey('intro'),
    stage: widget.stage,
    outro: false,
    onDone: () => setState(() => _view = _buildStep()),
  );

  /// The screen for the current step, with a fresh board.
  Widget _buildStep() {
    final stage = widget.stage;
    final title =
        '${stage.label} · ${_run.stepIndex + 1}/${stage.steps.length}';
    final key = ValueKey(_run.stepIndex);
    switch (_run.step) {
      case ObstacleStep(:final obstacle):
        return ObstacleView(
          key: key,
          title: title,
          gold: _run.gold,
          onSpend: _run.spendGold,
          scene: stage.scene,
          painting: obstaclePainting(stage.id, _run.stepIndex),
          run: ObstacleRun(
            obstacle: obstacle,
            dealer: _dealer,
            luck: _run.stats.luck,
            random: _state.random,
          ),
          onDone: () {
            _run.completeObstacle();
            _advance();
          },
        );
      case BattleStep(:final enemy):
        final battle = Battle(
          enemy: enemy,
          stats: _run.stats,
          dealer: _dealer,
          heroHp: _run.heroHp,
          gold: _run.gold,
          random: _state.random,
        );
        return BattleView(
          key: key,
          title: title,
          battle: battle,
          scene: stage.scene,
          onDone: () {
            if (battle.outcome == BattleOutcome.defeat) {
              _show(ResultScreen.defeat(stage: stage));
              return;
            }
            _run.completeBattle(
              heroHp: battle.heroHp,
              goldLeft: battle.gold,
              bonusGold: battle.longWordRewarded ? longWordGold : 0,
            );
            _advance();
          },
        );
    }
  }

  void _advance() {
    if (!_run.finished) {
      _fetchPainting(_run.stepIndex + 1);
      setState(() => _view = _buildStep());
      return;
    }
    // Saved before the closing pages, so leaving them loses nothing.
    final reward = _run.complete();
    _state.commit();
    setState(() {
      _reward = reward;
      _view = StoryView(
        key: const ValueKey('outro'),
        stage: widget.stage,
        outro: true,
        onDone: _showVictory,
      );
    });
  }

  void _showVictory() =>
      _show(ResultScreen.victory(stage: widget.stage, reward: _reward!));

  void _show(Widget screen) =>
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Үеэс гарах уу?'),
        content: const Text('Энэ оролдлогын зоос, туршлага хадгалагдахгүй.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Үлдэх', style: textStyle(15, weight: FontWeight.w700)),
          ),
          SizedBox(
            width: 110,
            child: GameButton(
              'Гарах',
              key: const Key('leave'),
              height: 44,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  /// Whether leaving now would throw away anything the player did.
  bool get _inProgress =>
      _reward == null && _view?.key != const ValueKey('intro');

  @override
  Widget build(BuildContext context) {
    final view = _view ??= widget.skipIntro ? _buildStep() : _intro();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_reward != null) {
          _showVictory();
        } else if (_inProgress) {
          _confirmLeave();
        } else {
          Navigator.of(context).pop();
        }
      },
      child: view,
    );
  }
}
