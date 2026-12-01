// Paints the small SVG subset produced by tool/make_art.py: <path> with
// absolute M L H V C Q Z, <circle>, <ellipse> and <rect>.
import 'package:flutter/material.dart';

const artNames = [
  'armor',
  'arrows',
  'banner',
  'bear',
  'belt',
  'blanket',
  'blizzard',
  'boat_river',
  'book',
  'bucket',
  'bush',
  'campfire',
  'cart',
  'cave',
  'chasm',
  'cliff',
  'cloud',
  'cow',
  'cradle',
  'cup',
  'darkness',
  'door',
  'drum',
  'eagle',
  'earring',
  'falcon',
  'fiddle',
  'fire_river',
  'gear_axe',
  'gear_boots',
  'gear_bow',
  'gear_cap',
  'gear_charm',
  'gear_deel',
  'gear_helmet',
  'gear_mail',
  'gear_sword',
  'ger',
  'hero',
  'horse',
  'ice_wall',
  'knucklebone',
  'lobsogoldoi',
  'log',
  'mangas',
  'onion',
  'rabbit',
  'raft',
  'ram',
  'rock',
  'sable',
  'sack',
  'saddle',
  'scene_cave',
  'scene_desert',
  'scene_mountain',
  'scene_night',
  'scene_steppe',
  'scene_winter',
  'scorpion',
  'scroll',
  'sheep',
  'shield',
  'snare',
  'snowdrift',
  'spring',
  'storm',
  'sun',
  'tent',
  'tree',
  'trial_betrayal',
  'trial_desert',
  'trial_discord',
  'trial_doubt',
  'trial_forget',
  'trial_gossip',
  'trial_lonely',
  'trial_mist',
  'trial_night',
  'trial_pride',
  'trial_sleep',
  'web',
  'well',
  'wild_ass',
  'wind',
  'wolf',
  'wrestlers',
  'yoke',
];

class Shape {
  const Shape(this.path, this.fill, this.stroke, this.strokeWidth);
  final Path path;
  final Color? fill;
  final Color? stroke;
  final double strokeWidth;
}

final _element = RegExp(r'<(path|circle|ellipse|rect)\s([^>]*?)/>');
final _attribute = RegExp(r'([\w-]+)="([^"]*)"');
final _token = RegExp(r'[A-Za-z]|-?\d*\.?\d+');

List<Shape> parseSvg(String source) => [
  for (final match in _element.allMatches(source))
    _shape(match[1]!, {
      for (final a in _attribute.allMatches(match[2]!)) a[1]!: a[2]!,
    }),
];

Shape _shape(String kind, Map<String, String> a) {
  double n(String key) => double.parse(a[key] ?? '0');
  final path = switch (kind) {
    'path' => parsePath(a['d']!),
    'circle' =>
      Path()..addOval(
        Rect.fromCircle(center: Offset(n('cx'), n('cy')), radius: n('r')),
      ),
    'ellipse' =>
      Path()..addOval(
        Rect.fromCenter(
          center: Offset(n('cx'), n('cy')),
          width: n('rx') * 2,
          height: n('ry') * 2,
        ),
      ),
    _ =>
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(n('x'), n('y'), n('width'), n('height')),
          Radius.circular(n('rx')),
        ),
      ),
  };
  return Shape(
    path,
    _color(a['fill'] ?? '#000000'),
    _color(a['stroke'] ?? 'none'),
    double.parse(a['stroke-width'] ?? '1'),
  );
}

/// `#RRGGBB`, `#RRGGBBAA` or `none`.
Color? _color(String value) {
  if (value == 'none') return null;
  final hex = value.substring(1);
  final alpha = hex.length == 8 ? hex.substring(6) : 'FF';
  return Color(int.parse('$alpha${hex.substring(0, 6)}', radix: 16));
}

Path parsePath(String d) {
  final tokens = [for (final m in _token.allMatches(d)) m[0]!];
  final path = Path();
  var i = 0;
  var command = '';
  var x = 0.0, y = 0.0;
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (double.tryParse(tokens[i]) == null) command = tokens[i++];
    switch (command) {
      case 'M':
        x = next();
        y = next();
        path.moveTo(x, y);
        command = 'L'; // further pairs are line segments
      case 'L':
        x = next();
        y = next();
        path.lineTo(x, y);
      case 'H':
        x = next();
        path.lineTo(x, y);
      case 'V':
        y = next();
        path.lineTo(x, y);
      case 'C':
        final x1 = next(), y1 = next(), x2 = next(), y2 = next();
        x = next();
        y = next();
        path.cubicTo(x1, y1, x2, y2, x, y);
      case 'Q':
        final x1 = next(), y1 = next();
        x = next();
        y = next();
        path.quadraticBezierTo(x1, y1, x, y);
      case 'Z':
        path.close();
      default:
        throw FormatException('Unsupported path command "$command"', d);
    }
  }
  return path;
}

class ArtLibrary {
  const ArtLibrary(this._shapes);

  final Map<String, List<Shape>> _shapes;

  List<Shape> operator [](String name) => _shapes[name] ?? const [];

  static Future<ArtLibrary> load(AssetBundle bundle) async => ArtLibrary({
    for (final name in artNames)
      name: parseSvg(await bundle.loadString('assets/art/$name.svg')),
  });
}

/// Makes the loaded art available to every [ArtView].
class ArtScope extends InheritedWidget {
  const ArtScope({super.key, required this.library, required super.child});

  final ArtLibrary library;

  static ArtLibrary of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ArtScope>()!.library;

  @override
  bool updateShouldNotify(ArtScope oldWidget) => oldWidget.library != library;
}

/// One drawing, or several stacked (a hero wearing equipment).
class ArtView extends StatelessWidget {
  ArtView(String name, {super.key, required this.size, this.zoom = false})
    : layers = [name];
  const ArtView.layered(this.layers, {super.key, required this.size})
    : zoom = false;

  /// Enlarges the drawing so its own bounds fill the box.
  final bool zoom;

  final List<String> layers;
  final double size;

  @override
  Widget build(BuildContext context) {
    final library = ArtScope.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ArtPainter([
          for (final name in layers) ...library[name],
        ], zoom),
      ),
    );
  }
}

/// A background drawing that covers its box, keeping the bottom edge.
class SceneView extends StatelessWidget {
  const SceneView(this.name, {super.key, this.child});

  final String name;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ScenePainter(ArtScope.of(context)[name]),
    child: child,
  );
}

/// Where the 120x120 drawing lands so that it covers [size].
Rect sceneRect(Size size) {
  final side = size.longestSide;
  return Rect.fromLTWH((size.width - side) / 2, size.height - side, side, side);
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.shapes);

  final List<Shape> shapes;

  @override
  void paint(Canvas canvas, Size size) {
    final target = sceneRect(size);
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(target.left, target.top);
    _ArtPainter(shapes, false).paint(canvas, target.size);
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      !identical(oldDelegate.shapes, shapes);
}

class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.shapes, this.zoom);

  final bool zoom;

  final List<Shape> shapes;

  @override
  void paint(Canvas canvas, Size size) {
    var view = const Rect.fromLTWH(0, 0, 120, 120);
    if (zoom && shapes.isNotEmpty) {
      final bounds = shapes
          .map((s) => s.path.getBounds())
          .reduce((a, b) => a.expandToInclude(b));
      view = Rect.fromCircle(
        center: bounds.center,
        radius: bounds.longestSide / 2 + 3,
      );
    }
    canvas.scale(size.width / view.width, size.height / view.height);
    canvas.translate(-view.left, -view.top);
    final paint = Paint()..strokeJoin = StrokeJoin.round;
    for (final shape in shapes) {
      if (shape.fill != null) {
        canvas.drawPath(
          shape.path,
          paint
            ..style = PaintingStyle.fill
            ..color = shape.fill!,
        );
      }
      if (shape.stroke != null) {
        canvas.drawPath(
          shape.path,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = shape.strokeWidth
            ..color = shape.stroke!,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ArtPainter oldDelegate) {
    if (oldDelegate.shapes.length != shapes.length) return true;
    for (var i = 0; i < shapes.length; i++) {
      if (!identical(oldDelegate.shapes[i], shapes[i])) return true;
    }
    return false;
  }
}
