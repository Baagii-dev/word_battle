// Figma screen «02 Аяллын зам»: the stages of a book as places along a winding
// road, the first one at the bottom.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_state.dart';
import '../../game/data.dart';
import '../../game/models.dart';
import '../../game/progress.dart';
import '../../links.dart';
import '../battle_hero.dart';
import '../home_art.dart';
import '../theme.dart';
import '../widgets.dart';
import 'reader_screen.dart';
import 'shop_screen.dart';
import 'stage_screen.dart';

// The picture is an evening sky, so these keep their colours in both themes.
const _cream = Color(0xFFFFE9B8);
const _muted = Color(0xFFCDBB90);
const _locked = Color(0xFFA9A4B8);
const _glass = Color(0xDB0E1020);

/// Where the road passes in each row, as a part of the width.
const _bends = [0.28, 0.72, 0.31, 0.69];

double _bend(int index) => _bends[index % _bends.length];

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  Book _book = Book.tales;

  /// The row the road is scrolled to: the stage to play next.
  final _here = GlobalKey();
  int? _shown;

  void _scrollTo(int id) {
    if (_shown == id) return;
    _shown = id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _here.currentContext;
      if (row != null) Scrollable.ensureVisible(row, alignment: 0.3);
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.of(context).progress;
    final stages = stagesOf(_book);
    final next = stages.firstWhere(
      (s) => progress.isUnlocked(s) && !progress.cleared.contains(s.id),
      orElse: () => stages.last,
    );
    _scrollTo(next.id);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: homeNight,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const _Landscape(),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ScreenHeader(
                          title: 'Аяллын зам',
                          gold: progress.gold,
                          onArt: true,
                        ),
                        const SizedBox(height: 10),
                        _Books(
                          selected: _book,
                          onChanged: (book) => setState(() => _book = book),
                        ),
                        const SizedBox(height: 8),
                        _Level(progress),
                        const SizedBox(height: 4),
                        Expanded(child: _road(progress, stages, next)),
                        const SizedBox(height: 8),
                        GlassButton(
                          'Хэрэглэл ба дэлгүүр',
                          key: const Key('shop'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ShopScreen(),
                            ),
                          ),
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

  Widget _road(Progress progress, List<Stage> stages, Stage next) =>
      LayoutBuilder(
        builder: (context, box) {
          // Room under the road for the glow of the lowest place.
          const foot = 14.0;
          // The five tales share the room of a usual phone.
          final room = ((box.maxHeight - foot) / 5).clamp(104.0, 140.0);
          return ListView(
            // Each book starts at its own place.
            key: ValueKey(_book),
            reverse: true,
            padding: const EdgeInsets.only(bottom: foot),
            children: [
              // One child, so that every place is built and can be scrolled to.
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = stages.length - 1; i >= 0; i--)
                    KeyedSubtree(
                      key: stages[i].id == next.id
                          ? _here
                          : ValueKey(stages[i].id),
                      child: _Place(
                        stage: stages[i],
                        index: i,
                        count: stages.length,
                        cleared: progress.cleared.contains(stages[i].id),
                        unlocked: progress.isUnlocked(stages[i]),
                        room: room,
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      );
}

/// The painted steppe, darker above and below so that the road reads on it.
class _Landscape extends StatelessWidget {
  const _Landscape();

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
                  Color(0xEB070A1C),
                  Color(0x73070A1C),
                  Color(0x59070A1C),
                  Color(0xEB070A1C),
                ],
                stops: [0, 0.22, 0.75, 1],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The two books as one switch.
class _Books extends StatelessWidget {
  const _Books({required this.selected, required this.onChanged});

  final Book selected;
  final ValueChanged<Book> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: _glass,
      border: Border.all(color: const Color(0x99E9B44C)),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        for (final book in Book.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: book == selected,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: Key('book-${book.name}'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => onChanged(book),
                  child: Ink(
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: book == selected
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFFFE08A), Color(0xFFD99A33)],
                            )
                          : null,
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          book.title,
                          style: textStyle(
                            14,
                            weight: FontWeight.w900,
                            color: book == selected ? AppColors.ink : _cream,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Level extends StatelessWidget {
  const _Level(this.progress);

  final Progress progress;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        'Түвшин ${progress.level}',
        style: textStyle(12, weight: FontWeight.w700, color: _cream),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: MeterBar(
          value: progress.xpIntoLevel,
          max: xpPerLevel,
          color: AppColors.gold,
        ),
      ),
      const SizedBox(width: 8),
      Text(
        '${progress.xpIntoLevel} / $xpPerLevel',
        style: textStyle(11, color: _muted),
      ),
    ],
  );
}

/// One stage: its mark on the road and its name beside it.
class _Place extends StatelessWidget {
  const _Place({
    required this.stage,
    required this.index,
    required this.count,
    required this.cleared,
    required this.unlocked,
    required this.room,
  });

  final Stage stage;

  /// Counted from the bottom of the road.
  final int index;
  final int count;
  final bool cleared;
  final bool unlocked;

  /// The least height of the row.
  final double room;

  @override
  Widget build(BuildContext context) {
    final current = unlocked && !cleared;
    final mark = current ? 80.0 : 60.0;
    final open = unlocked
        ? () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => StageScreen(stage: stage)),
          )
        : null;
    final left = _bend(index) < 0.5;
    return LayoutBuilder(
      builder: (context, box) {
        final x = box.maxWidth * _bend(index);
        final circle = Semantics(
          button: unlocked,
          enabled: unlocked,
          label:
              '${stage.number}. ${stage.name}, '
              '${cleared
                  ? 'дууссан'
                  : unlocked
                  ? 'тоглох'
                  : 'түгжээтэй'}',
          child: GestureDetector(
            key: Key('stage-${stage.id}'),
            behavior: HitTestBehavior.opaque,
            onTap: open,
            child: _Mark(size: mark, cleared: cleared, unlocked: unlocked),
          ),
        );
        final label = Align(
          alignment: left ? Alignment.centerLeft : Alignment.centerRight,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 230),
            child: GestureDetector(
              onTap: open,
              child: _Name(stage: stage, cleared: cleared, unlocked: unlocked),
            ),
          ),
        );
        return CustomPaint(
          painter: _RoadPainter(index: index, count: count),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: room),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: left
                    ? [
                        SizedBox(width: x - mark / 2),
                        circle,
                        const SizedBox(width: 10),
                        Expanded(child: label),
                      ]
                    : [
                        Expanded(child: label),
                        const SizedBox(width: 10),
                        circle,
                        SizedBox(width: box.maxWidth - x - mark / 2),
                      ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A finished place is ticked, the next one shows the hero, the rest are shut.
class _Mark extends StatelessWidget {
  const _Mark({
    required this.size,
    required this.cleared,
    required this.unlocked,
  });

  final double size;
  final bool cleared;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final current = unlocked && !cleared;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: unlocked ? null : const Color(0xF2151B38),
        gradient: unlocked
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE08A), Color(0xFFB9771F)],
              )
            : null,
        boxShadow: [
          if (current)
            const BoxShadow(color: Color(0xFFFFB347), blurRadius: 26),
          const BoxShadow(
            color: Color(0x99000000),
            offset: Offset(0, 5),
            blurRadius: 8,
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: unlocked ? const Color(0xFFFFF0B8) : const Color(0xFF6C6A78),
          width: current ? 4 : 2.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: current
          ? HeroFace(size: size)
          : Icon(
              cleared ? Icons.check_rounded : Icons.lock,
              size: size * (cleared ? 0.6 : 0.4),
              color: cleared ? AppColors.ink : _locked,
            ),
    );
  }
}

class _Name extends StatelessWidget {
  const _Name({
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: _glass,
        border: Border.all(
          color: unlocked ? const Color(0xCCE9B44C) : const Color(0x996C6A78),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${stage.number}. ${stage.name}',
            style: textStyle(
              13,
              weight: FontWeight.w700,
              color: unlocked ? _cream : _locked,
            ),
          ),
          const SizedBox(height: 3),
          if (cleared) ...[
            Text(
              'Сургамж: ${stage.tale.moral}',
              style: textStyle(11, color: const Color(0xFF8FDB97)),
            ),
            const SizedBox(height: 6),
            // A finished story can be read again without replaying it. The
            // chronicle is told in short, so the talks about it sit beside it.
            if (stage.book == Book.chronicle && stage.video != null)
              Row(
                children: [
                  Expanded(
                    child: _CardButton(
                      buttonKey: Key('read-${stage.id}'),
                      icon: Icons.menu_book,
                      label: 'Товч өгүүлэл',
                      onTap: () => ReaderScreen.open(context, stage),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _CardButton(
                      buttonKey: Key('podcast-${stage.id}'),
                      icon: Icons.headphones,
                      label: 'Подкаст',
                      onTap: () async {
                        final url = stage.video!;
                        if (!await openLink(url)) {
                          await Clipboard.setData(ClipboardData(text: url));
                        }
                      },
                    ),
                  ),
                ],
              )
            else
              _CardButton(
                buttonKey: Key('read-${stage.id}'),
                icon: Icons.menu_book,
                label: ReaderScreen.buttonLabel(stage.book),
                onTap: () => ReaderScreen.open(context, stage),
              ),
          ] else if (unlocked) ...[
            Text(
              'Саад ×$obstacles · $fight: ${boss.name}',
              style: textStyle(11, color: _muted),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'Тоглох',
                    style: textStyle(
                      13,
                      weight: FontWeight.w900,
                      color: const Color(0xFFFF9C6A),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward,
                  size: 15,
                  color: Color(0xFFFF9C6A),
                ),
              ],
            ),
          ] else
            Text(
              'Түгжээтэй',
              style: textStyle(11, color: const Color(0xFF8A859A)),
            ),
        ],
      ),
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: const Color(0xFF1D2752),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0x80E9B44C)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: _cream),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: textStyle(12, weight: FontWeight.w700, color: _cream),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _RoadPainter extends CustomPainter {
  const _RoadPainter({required this.index, required this.count});

  final int index;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * _bend(index);
    final middle = size.height / 2;
    final reach = size.height * 0.24;
    double halfway(int other) => (x + size.width * _bend(other)) / 2;

    final road = Path();
    if (index > 0) {
      final below = halfway(index - 1);
      road
        ..moveTo(below, size.height)
        ..cubicTo(below, size.height - reach, x, middle + reach, x, middle);
    }
    if (index < count - 1) {
      final above = halfway(index + 1);
      road
        ..moveTo(x, middle)
        ..cubicTo(x, middle - reach, above, reach, above, 0);
    }

    canvas.drawPath(
      road,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..color = const Color(0xB32A1604),
    );
    final dot = Paint()..color = AppColors.goldLight;
    for (final piece in road.computeMetrics()) {
      for (var along = 6.0; along < piece.length; along += 13) {
        canvas.drawCircle(piece.getTangentForOffset(along)!.position, 2.4, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.index != index || old.count != count;
}
