// Plays through the real app in both themes and writes, for every screen:
//   docs/screenshots/<theme>/<id>.png   a picture of the screen
//   tool/figma/design.json              its layers
//   tool/figma/pictures/<name>.png      the paintings and painted ornaments
//                                       its image layers name (not committed)
//
// Layers are boxes, words and icons that stay editable. Whatever has no such
// shape (paintings, painters, tilted or filtered widgets) is a picture.
// To build them in a Figma file, see tool/figma/README.md.
//
//   flutter test tool/export_screens_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/app.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/progress.dart';
import 'package:word_game/ui/screens/battle_view.dart';
import 'package:word_game/ui/screens/obstacle_view.dart';
import 'package:word_game/ui/home_art.dart';
import 'package:word_game/ui/svg_art.dart';
import 'package:word_game/ui/theme.dart';
import 'package:word_game/ui/widgets.dart';

import 'package:word_game/account/progress_cloud.dart';

import '../test/shared/bot.dart';
import '../test/shared/fake_account.dart';
import '../test/shared/ui_driver.dart';
import '../test/support.dart';

const _boundary = Key('shot');
const _scale = 2.0;
const _out = 'tool/figma/pictures';

/// Pictures found while walking a screen, drawn to PNG afterwards.
final _pending = <Map<String, Object?>, ui.Picture Function()>{};

/// A layer holding a picture of what [paint] draws in a box of [size],
/// placed with [transform] onto the screen.
Map<String, Object?> _picture(
  String name,
  Matrix4 transform,
  Rect local,
  void Function(PaintingContext context) paint, {
  Rect? clip,
}) {
  var target = MatrixUtils.transformRect(transform, local);
  // Whole pixels, kept inside the screen: Figma clips there anyway.
  target = Rect.fromLTRB(
    target.left.floorToDouble(),
    target.top.floorToDouble(),
    target.right.ceilToDouble(),
    target.bottom.ceilToDouble(),
  ).intersect(const Rect.fromLTWH(-24, -24, _width + 48, _height + 48));
  if (clip != null) target = target.intersect(clip);
  final node = <String, Object?>{
    't': 'image',
    'n': name,
    'x': _round(target.left),
    'y': _round(target.top),
    'w': _round(target.width),
    'h': _round(target.height),
  };
  if (target.width < 1 || target.height < 1) return {...node, 't': 'none'};
  final root = OffsetLayer();
  final context = PaintingContext(root, Rect.largest);
  context.pushTransform(true, Offset.zero, transform, (c, offset) => paint(c));
  // ignore: invalid_use_of_protected_member
  context.stopRecordingIfNeeded();
  final at = target;
  _pending[node] = () {
    final builder = ui.SceneBuilder();
    final outer = Matrix4.diagonal3Values(_scale, _scale, 1)
      ..translateByDouble(-at.left, -at.top, 0, 1);
    builder.pushTransform(outer.storage);
    // ignore: invalid_use_of_protected_member
    root.addToScene(builder);
    builder.pop();
    final scene = builder.build();
    final image = scene.toImageSync(
      (at.width * _scale).round(),
      (at.height * _scale).round(),
    );
    scene.dispose();
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImage(image, Offset.zero, Paint());
    node['pw'] = image.width;
    node['ph'] = image.height;
    return recorder.endRecording();
  };
  return node;
}

const _width = 393.0, _height = 852.0;

String _hex(Color c) {
  String two(double v) =>
      (v * 255).round().toRadixString(16).padLeft(2, '0').toUpperCase();
  final alpha = c.a >= 0.999 ? '' : two(c.a);
  return '#${two(c.r)}${two(c.g)}${two(c.b)}$alpha';
}

double _round(double v) => (v * 100).roundToDouble() / 100;

/// The SVG of one or more art files stacked, optionally zoomed like [ArtView].
String _artSvg(ArtView view, ArtLibrary library) {
  final body = [
    for (final name in view.layers)
      File('assets/art/$name.svg')
          .readAsStringSync()
          .trim()
          .replaceFirst(RegExp(r'^<svg[^>]*>'), '')
          .replaceFirst(RegExp(r'</svg>$'), ''),
  ].join();
  var box = '0 0 120 120';
  if (view.zoom) {
    final bounds = [for (final n in view.layers) ...library[n]]
        .map((s) => s.path.getBounds())
        .reduce((a, b) => a.expandToInclude(b));
    final r = bounds.longestSide / 2 + 3;
    box = [
      bounds.center.dx - r,
      bounds.center.dy - r,
      r * 2,
      r * 2,
    ].map(_round).join(' ');
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$box">$body</svg>';
}

/// Turns the widgets on screen into a tree of layers.
class _Exporter {
  _Exporter(this.root, this.library, this.art);

  final RenderObject root;
  final ArtLibrary library;

  /// Shared drawings, keyed by their SVG source.
  final Map<String, int> art;

  Rect _rect(RenderBox box) => MatrixUtils.transformRect(
    box.getTransformTo(root),
    Offset.zero & box.size,
  );

  Map<String, Object?> _node(String type, String name, Rect r) => {
    't': type,
    'n': name,
    'x': _round(r.left),
    'y': _round(r.top),
    'w': _round(r.width),
    'h': _round(r.height),
  };

  List<Map<String, Object?>> walk(Element element) {
    final widget = element.widget;
    final render = element is RenderObjectElement ? element.renderObject : null;
    final key = widget.key;
    final keyName = key is ValueKey<String> && key != _boundary
        ? key.value
        : null;

    List<Map<String, Object?>> children() {
      final result = <Map<String, Object?>>[];
      element.debugVisitOnstageChildren((c) => result.addAll(walk(c)));
      return result;
    }

    RenderBox? box() {
      final found = element.renderObject;
      return found is RenderBox && found.hasSize ? found : null;
    }

    List<Map<String, Object?>> group(
      String name, [
      Map<String, Object?> style = const {},
    ]) {
      final own = box();
      final inner = children();
      if (own == null) return inner;
      return [
        {..._node('frame', name, _rect(own)), ...style, 'c': inner},
      ];
    }

    if (widget is Opacity) {
      if (widget.opacity == 0) return const [];
      if (widget.opacity < 1) {
        return group('Faded', {'opacity': widget.opacity});
      }
    }
    if (widget is GoldTitle) {
      final own = box()!;
      final texts = <Map<String, Object?>>[];
      void find(Element e) {
        if (e.widget is RichText && e.renderObject is RenderParagraph) {
          texts.addAll(
            _text(e.widget as RichText, e.renderObject! as RenderParagraph),
          );
        }
        e.debugVisitOnstageChildren(find);
      }

      element.debugVisitOnstageChildren(find);
      // The dark edge first, then the gold letters over it.
      final edge = {
        ...texts.first,
        'stroke': '#3A1606',
        'sw': _round(widget.size * 0.1),
        'fill': '#3A1606',
        'shadow': [
          ['#000000BF', 0, 6, 12],
          ['#FF9A2E59', 0, 0, 28],
        ],
      };
      final face = {
        ...texts.first,
        'fill': _hex(widget.colors[1]),
        'tgrad': [
          for (var i = 0; i < widget.colors.length; i++)
            [
              const [0.2, 0.5, 0.82][i],
              _hex(widget.colors[i]),
            ],
        ],
      };
      return [
        {
          ..._node('frame', 'Title ${widget.text}', _rect(own)),
          'c': [edge, face],
        },
      ];
    }
    if (widget is ImageFiltered ||
        widget is ColorFiltered ||
        widget is ShaderMask ||
        widget is ClipOval ||
        widget is ClipPath) {
      bool hasText(Element e) {
        if (e.widget is RichText && e.widget is! Icon) return true;
        var found = false;
        e.debugVisitOnstageChildren((c) => found = found || hasText(c));
        return found;
      }

      final own = box();
      if (own == null) return const [];
      if (!hasText(element)) {
        // A flat colour filter or blur: keep the look as one picture.
        final grow = widget is ImageFiltered ? 18.0 : 0.0;
        return [
          _picture(
            'Picture',
            own.getTransformTo(root),
            (Offset.zero & own.size).inflate(grow),
            (context) => own.paint(context, Offset.zero),
          ),
        ];
      }
    }
    // A tab's highlight is painted by its Material, not by a box of its own.
    if (widget is Ink && widget.decoration is BoxDecoration) {
      return _decorated(
        widget.decoration! as BoxDecoration,
        box()!,
        children(),
      );
    }
    // The field's fill and border are painted below its words.
    if (widget is InputDecorator) {
      final inner = children();
      return [
        ...inner.where((n) => n['t'] == 'image'),
        ...inner.where((n) => n['t'] != 'image'),
      ];
    }
    // Something turned on its side keeps its look only as a picture.
    if (widget is Transform && widget.transform.entry(1, 0).abs() > 0.01) {
      final own = box()!;
      return [
        _picture(
          'Tilted',
          own.getTransformTo(root),
          (Offset.zero & own.size).inflate(own.size.longestSide * 0.25),
          (context) => own.paint(context, Offset.zero),
        ),
      ];
    }
    if (render is RenderImage && render.hasSize) {
      if (render.image == null) throw StateError('image not loaded: $widget');
      final provider = element.findAncestorWidgetOfExactType<Image>()?.image;
      final name = provider is AssetImage
          ? provider.assetName.split('/').last
          : 'picture';
      return [
        _picture(
          'Image $name',
          render.getTransformTo(root),
          Offset.zero & render.size,
          (context) => render.paint(context, Offset.zero),
        ),
      ];
    }
    if (widget is CustomPaint && render is RenderCustomPaint) {
      final own = box()!;
      // What a painter draws behind and in front of the child.
      Map<String, Object?>? painted(CustomPainter? painter, String name) {
        if (painter == null || own.size.isEmpty) return null;
        return _picture(
          name,
          own.getTransformTo(root),
          (Offset.zero & own.size).inflate(8),
          (context) => painter.paint(context.canvas, own.size),
        );
      }

      final kind = '${widget.painter ?? widget.foregroundPainter}'
          .replaceAll(RegExp(r"^Instance of '_?|'$"), '')
          .replaceAll('Painter', '')
          .split('(')
          .first
          .split('#')
          .first;
      final back = painted(widget.painter, 'Drawing $kind');
      final front = painted(widget.foregroundPainter, 'Drawing $kind');
      return [?back, ...children(), ?front];
    }
    if (widget is ArtView) {
      final svg = _artSvg(widget, library);
      return [
        {
          ..._node('art', 'Art ${widget.layers.first}', _rect(box()!)),
          'art': art.putIfAbsent(svg, () => art.length),
        },
      ];
    }
    if (widget is RichText && render is RenderParagraph) {
      return _text(widget, render);
    }

    // Named layers: widgets with a key, and the shared components.
    final component = switch (widget) {
      GameButton(:final label) => 'Button: $label',
      LetterTile(:final letter) => 'Tile $letter',
      ScreenHeader() => 'Header',
      Panel() => 'Panel',
      GoldChip() => 'Gold chip',
      MeterBar() => 'Meter',
      TileRack() => 'Tile rack',
      WordBar() => 'Word bar',
      _ => null,
    };
    // A scrolled page keeps what is above its top hidden, with a name or not.
    if (keyName != null) {
      return group(keyName, {
        if (widget is SingleChildScrollView || widget is Viewport) 'clip': true,
      });
    }
    if (component != null) return group(component);

    if (widget is DecoratedBox && widget.decoration is BoxDecoration) {
      return _decorated(widget.decoration as BoxDecoration, box()!, children());
    }
    if (widget is ColoredBox) {
      return group('Fill', {'fill': _hex(widget.color)});
    }
    if (widget is Material &&
        widget.color != null &&
        widget.type != MaterialType.transparency) {
      final radius = widget.borderRadius?.resolve(TextDirection.ltr).topLeft.x;
      return group('Surface', {'fill': _hex(widget.color!), 'r': radius ?? 0});
    }
    if (widget is ClipRRect) {
      final radius = widget.borderRadius.resolve(TextDirection.ltr).topLeft.x;
      return group('Clip', {'r': radius, 'clip': true});
    }
    // A page scrolled down has text above its top, which must stay hidden.
    if (widget is Viewport || widget is SingleChildScrollView) {
      return group('Scroll area', {'clip': true});
    }
    return children();
  }

  List<Map<String, Object?>> _decorated(
    BoxDecoration decoration,
    RenderBox box,
    List<Map<String, Object?>> inner,
  ) {
    final rect = _rect(box);
    final scale = rect.width / box.size.width;
    final node = {..._node('frame', 'Box', rect), 'c': inner};
    if (decoration.color != null) node['fill'] = _hex(decoration.color!);
    if (decoration.shape == BoxShape.circle) {
      node['r'] = rect.shortestSide / 2;
    } else if (decoration.borderRadius != null) {
      final r = decoration.borderRadius!.resolve(TextDirection.ltr).topLeft.x;
      node['r'] = min(r * scale, rect.shortestSide / 2);
    }
    final gradient = decoration.gradient;
    if (gradient is LinearGradient) {
      node['grad'] = [
        for (var i = 0; i < gradient.colors.length; i++)
          [
            gradient.stops?[i] ?? i / max(1, gradient.colors.length - 1),
            _hex(gradient.colors[i]),
          ],
      ];
    }
    if (gradient is RadialGradient) {
      final center = gradient.center.resolve(TextDirection.ltr);
      node['radial'] = {
        'cx': _round((center.x + 1) / 2),
        'cy': _round((center.y + 1) / 2),
        'rx': _round(
          gradient.radius * min(rect.width, rect.height) / rect.width,
        ),
        'ry': _round(
          gradient.radius * min(rect.width, rect.height) / rect.height,
        ),
        'stops': [
          for (var i = 0; i < gradient.colors.length; i++)
            [
              gradient.stops?[i] ?? i / max(1, gradient.colors.length - 1),
              _hex(gradient.colors[i]),
            ],
        ],
      };
    }
    if (gradient is LinearGradient) {
      final from = gradient.begin.resolve(TextDirection.ltr);
      final to = gradient.end.resolve(TextDirection.ltr);
      node['axis'] = [
        (from.x + 1) / 2,
        (from.y + 1) / 2,
        (to.x + 1) / 2,
        (to.y + 1) / 2,
      ];
    }
    if (decoration.boxShadow case final shadows? when shadows.isNotEmpty) {
      node['shadow'] = [
        for (final s in shadows)
          [
            _hex(s.color),
            s.offset.dx,
            s.offset.dy,
            s.blurRadius,
            s.spreadRadius,
          ],
      ];
    }
    if (decoration.image != null) {
      throw StateError('add decoration images to the export');
    }
    final border = decoration.border;
    if (border is Border) {
      if (border.isUniform) {
        if (border.top.style != BorderStyle.none) {
          node['stroke'] = _hex(border.top.color);
          node['sw'] = _round(border.top.width * scale);
        }
      } else if (border.bottom.style != BorderStyle.none) {
        // Dividers only draw one side.
        final h = max(border.bottom.width, 0.5);
        inner.add({
          ..._node(
            'rect',
            'Divider',
            Rect.fromLTWH(rect.left, rect.bottom - h, rect.width, h),
          ),
          'fill': _hex(border.bottom.color),
        });
      }
    }
    return [node];
  }

  List<Map<String, Object?>> _text(RichText widget, RenderParagraph render) {
    final content = widget.text.toPlainText();
    final style = widget.text.style!;
    if (content.isEmpty) return const [];
    final full = _rect(render);
    final scale = full.height / render.size.height;
    // A Text.rich may colour only its runs: take the first run's colour.
    Color? runColor(InlineSpan span) {
      if (span.style?.color case final c?) return c;
      // An outline drawn with a stroke paint.
      if (span.style?.foreground?.color case final c?) return c;
      if (span is TextSpan) {
        for (final child in span.children ?? const <InlineSpan>[]) {
          if (runColor(child) case final c?) return c;
        }
      }
      return null;
    }

    final color = _hex(runColor(widget.text)!);
    if (style.fontFamily == 'MaterialIcons') {
      const icons = {0xe15e: 'chevron_left', 0xe15f: 'chevron_right'};
      final code = content.runes.first;
      final name =
          icons[code] ??
          {
            Icons.chevron_left.codePoint: 'chevron_left',
            Icons.chevron_right.codePoint: 'chevron_right',
            Icons.lock.codePoint: 'lock',
            Icons.brightness_auto.codePoint: 'brightness_auto',
            Icons.light_mode.codePoint: 'light_mode',
            Icons.dark_mode.codePoint: 'dark_mode',
            Icons.settings.codePoint: 'settings',
            Icons.person_outline.codePoint: 'person_outline',
            Icons.account_circle.codePoint: 'account_circle',
            Icons.arrow_forward.codePoint: 'arrow_forward',
            Icons.backspace_outlined.codePoint: 'backspace_outlined',
            Icons.check_rounded.codePoint: 'check_rounded',
            Icons.lightbulb_outline.codePoint: 'lightbulb_outline',
            Icons.menu_book.codePoint: 'menu_book',
            Icons.headphones.codePoint: 'headphones',
            Icons.person.codePoint: 'person',
            Icons.settings_rounded.codePoint: 'settings',
            Icons.person_rounded.codePoint: 'person',
            Icons.lock_rounded.codePoint: 'lock',
            Icons.play_arrow_rounded.codePoint: 'play_arrow_rounded',
            Icons.shuffle.codePoint: 'shuffle',
            Icons.swap_horiz.codePoint: 'swap_horiz',
            Icons.spellcheck.codePoint: 'spellcheck',
            Icons.flash_on.codePoint: 'flash_on',
            Icons.auto_awesome.codePoint: 'auto_awesome',
            Icons.backpack_outlined.codePoint: 'backpack_outlined',
            Icons.shield_outlined.codePoint: 'shield_outlined',
            Icons.landscape_outlined.codePoint: 'landscape_outlined',
          }[code] ??
          (throw StateError('Add the icon $code to the export'));
      return [
        {..._node('icon', name, full), 'fill': color},
      ];
    }
    final size = widget.textScaler.scale(style.fontSize!);
    final lineHeight = size * (style.height ?? 1.172);
    final lines = (render.size.height / lineHeight).round();
    var rect = full;
    if (lines <= 1) {
      // The glyph bounds, so that centred text stays centred in Figma.
      final boxes = render.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: content.length),
      );
      if (boxes.isNotEmpty) {
        final local = boxes
            .map((b) => b.toRect())
            .reduce((a, b) => a.expandToInclude(b));
        rect = MatrixUtils.transformRect(render.getTransformTo(root), local);
      }
    }
    return [
      {
        if (lines > 1) 'rows': _rows(widget, render, content),
        if (_runs(widget.text, style) case final runs when runs.isNotEmpty)
          'runs': lines > 1 ? _onRows(runs, widget, render, content) : runs,
        ..._node('text', content, rect),
        'fill': color,
        'size': _round(size * scale),
        'weight': (style.fontWeight ?? FontWeight.w400).value,
        'line': _round(lineHeight * scale),
        'align': render.textAlign.name,
        'multi': lines > 1,
        if (style.shadows case final shadows? when shadows.isNotEmpty)
          'shadow': [
            for (final s in shadows)
              [_hex(s.color), s.offset.dx, s.offset.dy, s.blurRadius],
          ],
        if (style.letterSpacing case final ls? when ls != 0) 'ls': ls,
      },
    ];
  }

  /// Parts of a rich text whose colour, weight or underline differ.
  List<Map<String, Object?>> _runs(InlineSpan root, TextStyle base) {
    final runs = <Map<String, Object?>>[];
    var offset = 0;
    void visit(InlineSpan span, TextStyle inherited) {
      if (span is! TextSpan) return;
      final style = inherited.merge(span.style);
      final text = span.text;
      if (text != null) {
        final underline = style.decoration == TextDecoration.underline;
        if (style.color != base.color ||
            style.fontWeight != base.fontWeight ||
            underline) {
          runs.add({
            'start': offset,
            'end': offset + text.length,
            'fill': _hex(style.color!),
            'weight': (style.fontWeight ?? FontWeight.w400).value,
            'underline': underline,
          });
        }
        offset += text.length;
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, style);
      }
    }

    visit(root, base);
    return runs;
  }

  /// Moves [runs] from positions in the sentence to positions in the rows
  /// joined by line breaks.
  List<Map<String, Object?>> _onRows(
    List<Map<String, Object?>> runs,
    RichText widget,
    RenderParagraph render,
    String content,
  ) {
    final result = <Map<String, Object?>>[];
    var from = 0;
    var joined = 0;
    for (final row in _rows(widget, render, content)) {
      final at = content.indexOf(row, from);
      for (final run in runs) {
        final start = max(run['start']! as int, at);
        final end = min(run['end']! as int, at + row.length);
        if (start < end) {
          result.add({
            ...run,
            'start': joined + start - at,
            'end': joined + end - at,
          });
        }
      }
      from = at + row.length;
      joined += row.length + 1;
    }
    return result;
  }

  /// The lines as the app wraps them, so Figma breaks in the same places.
  List<String> _rows(RichText widget, RenderParagraph render, String content) {
    final painter = TextPainter(
      text: widget.text,
      textAlign: render.textAlign,
      textDirection: TextDirection.ltr,
      textScaler: widget.textScaler,
    )..layout(maxWidth: render.size.width);
    final rows = <String>[];
    var offset = 0;
    while (offset < content.length) {
      final range = painter.getLineBoundary(TextPosition(offset: offset));
      rows.add(content.substring(offset, max(range.end, offset + 1)).trim());
      offset = max(range.end, offset + 1);
      while (offset < content.length && content[offset].trim().isEmpty) {
        offset++;
      }
    }
    painter.dispose();
    return rows;
  }
}

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
    );
  }
  await loader.load();
}

/// Places pictures side by side with transparent gaps, at two thirds of their
/// size: still sharp on a slide, and the report stays small enough to send.
Future<void> _strip(List<String> paths, String out) async {
  const gap = 60.0;
  const scale = 2 / 3;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(scale);
  final smooth = Paint()..filterQuality = FilterQuality.high;
  var x = 0.0;
  var height = 0;
  for (final path in paths) {
    final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
    final image = (await codec.getNextFrame()).image;
    canvas.drawImage(image, Offset(x, 0), smooth);
    x += image.width + gap;
    height = max(height, image.height);
  }
  final strip = await recorder.endRecording().toImage(
    ((x - gap) * scale).round(),
    (height * scale).round(),
  );
  final bytes = await strip.toByteData(format: ui.ImageByteFormat.png);
  File(out).writeAsBytesSync(bytes!.buffer.asUint8List());
}

/// [node] without the pictures that turned out empty.
Map<String, Object?> _withoutBlanks(Map<String, Object?> node) => {
  ...node,
  if (node['c'] case final List<Map<String, Object?>> children)
    'c': [
      for (final child in children)
        if (child['t'] != 'none') _withoutBlanks(child),
    ],
};

/// Pictures decode outside the test's clock: waits for every one on screen.
Future<void> _loadImages(WidgetTester tester) async {
  for (var round = 0; round < 3; round++) {
    final wanted = <(ImageProvider, Element)>[];
    for (final element in find.byType(Image, skipOffstage: false).evaluate()) {
      wanted.add(((element.widget as Image).image, element));
    }
    await tester.runAsync(() async {
      for (final (provider, element) in wanted) {
        await precacheImage(provider, element);
      }
    });
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('export screens', (tester) async {
    Directory(_out).createSync(recursive: true);
    final flutter = Platform.environment['FLUTTER_ROOT']!;
    await _font('Nunito', [
      for (final w in ['Regular', 'Bold', 'ExtraBold', 'Black'])
        'assets/fonts/Nunito-$w.ttf',
    ]);
    await _font('MaterialIcons', [
      '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
    // An iPhone 15 Pro, with room for the status bar and home indicator.
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(_width * 2, _height * 2);
    tester.view.padding = const FakeViewPadding(top: 118, bottom: 68);
    tester.view.viewPadding = const FakeViewPadding(top: 118, bottom: 68);
    addTearDown(tester.view.reset);

    final library = realArt();
    final art = <String, int>{};
    final screens = <Map<String, Object?>>[];

    for (final theme in ['light', 'dark']) {
      Directory('docs/screenshots/$theme').createSync(recursive: true);
      final colors = theme == 'dark' ? GameColors.dark : GameColors.light;

      Future<AppState> start(
        Progress progress, {
        int seed = 4,
        FakeAuth? auth,
      }) async {
        final state = AppState(
          auth: auth ?? FakeAuth(),
          cloud: FakeCloud(),
          accountCache: MemoryAccountCache(),
          cloudWait: const Duration(milliseconds: 50),
          dictionary: realDictionary,
          art: library,
          store: MemoryStore(),
          progress: progress..theme = theme,
          random: Random(seed),
        );
        // A new key forces a fresh navigator.
        await tester.pumpWidget(
          RepaintBoundary(
            key: _boundary,
            child: WordGameApp(key: UniqueKey(), state: state),
          ),
        );
        await tester.pumpAndSettle();
        return state;
      }

      Future<void> capture(String id, String name) async {
        // Lets ink splashes and tile animations finish.
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        await _loadImages(tester);
        _pending.clear();
        final element = tester.element(find.byKey(_boundary));
        final boundary = element.renderObject! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('docs/screenshots/$theme/$id.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
        });
        final layers = _Exporter(boundary, library, art).walk(element);
        screens.add({
          'id': id,
          'theme': theme,
          'name': name,
          'fill': _hex(colors.background),
          'c': layers,
        });
        await tester.runAsync(() async {
          for (final MapEntry(key: node, value: draw) in _pending.entries) {
            final picture = draw();
            final image = await picture.toImage(
              node['pw']! as int,
              node['ph']! as int,
            );
            final pixels = (await image.toByteData())!.buffer.asUint8List();
            var blank = true;
            for (var i = 3; blank && i < pixels.length; i += 4) {
              blank = pixels[i] < 4;
            }
            if (blank) {
              node['t'] = 'none';
              continue;
            }
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            final bytes = data!.buffer.asUint8List();
            // Named by content, so that a picture used twice is stored once.
            var hash = 0xcbf29ce484222325;
            for (final b in bytes) {
              hash = ((hash ^ b) * 0x100000001b3) & 0x7fffffffffffffff;
            }
            final file = '${hash.toRadixString(16)}.png';
            File('$_out/$file').writeAsBytesSync(bytes);
            node['src'] = file;
          }
          _pending.clear();
        });
      }

      Future<void> tapAll(List<int> picks) async {
        for (final index in picks) {
          await tester.tapAndSettle(Key('tile-$index'));
        }
      }

      await start(Progress());
      await capture('home', '01 Нүүр');
      await tester.tapAndSettle(const Key('rules'));
      await capture('rules', '16 Дүрэм');
      await tester.tapAndSettle(const Key('back'));
      await tester.tapAndSettle(const Key('settings'));
      await capture('settings', '17 Тохиргоо');

      await start(Progress());
      await tester.play();
      await tester.tapAndSettle(const Key('book-chronicle'));
      await capture('chronicle_map', '18 Нууц товчоо');
      await tester.tapAndSettle(const Key('stage-101'));
      await capture('chronicle_story', '19 Бүлгийн эхлэл');
      await tester.tapAndSettle(const Key('story-skip'));
      await capture('chronicle_obstacle', '20 Бүлгийн саад');
      await reachBattle(tester);
      await capture('chronicle_battle', '21 Бүлгийн сорилт');

      // A finished chapter: the page that ends it, its card on the map and the
      // short retelling. The whole text and the talks are linked from these.
      {
        final strong = Progress(
          gold: 500,
          xp: 600,
          owned: {for (final item in items) item.id},
        );
        for (final id in ['sword', 'helmet', 'mail', 'boots', 'amulet']) {
          strong.equip(itemById(id));
        }
        final state = await start(strong);
        await tester.play();
        await tester.tapAndSettle(const Key('book-chronicle'));
        await tester.tapAndSettle(const Key('stage-101'));
        await tester.tapAndSettle(const Key('story-skip'));
        await reachBattle(tester);
        for (
          var i = 0;
          i < 60 && find.byKey(const Key('continue')).evaluate().isEmpty;
          i++
        ) {
          await playTurn(tester, state);
        }
        await tester.tapAndSettle(const Key('continue'));
        for (var i = 1; i < chronicle.first.tale.outro.length; i++) {
          await tester.tapAndSettle(const Key('story-next'));
        }
        await tester.ensureVisible(find.byKey(const Key('open-video')));
        await capture('chronicle_outro', '21б Бүлгийн сургамжийн хуудас');
      }
      await start(Progress(cleared: {1, 101}));
      await tester.play();
      await tester.tapAndSettle(const Key('book-chronicle'));
      await capture('chronicle_map_cleared', '18б Нууц товчоо · бүлэг дууссан');
      await tester.tapAndSettle(const Key('read-101'));
      await tester.ensureVisible(find.byKey(const Key('open-reader-video')));
      await capture('chronicle_reader', '21в Бүлгийн товч өгүүлэл');

      await start(
        Progress(gold: 140, owned: {'axe', 'cap'})
          ..equip(itemById('axe'))
          ..equip(itemById('cap')),
      );
      await tester.tapAndSettle(const Key('home-shop'));
      await capture('shop', '14 Хэрэглэл');

      Future<void> openStage() async {
        await tester.tapAndSettle(const Key('stage-1'));
        await tester.tapAndSettle(const Key('story-skip'));
      }

      // Find a game in which the second word finishes the wolf.
      List<int> best() => bestPicks(
        tester.widget<BattleView>(find.byType(BattleView)).battle,
        realDictionary.common,
      )!;
      var seed = 0;
      while (true) {
        expect(++seed, lessThan(400), reason: 'no two-word victory found');
        await start(Progress(), seed: seed);
        await tester.play();
        await openStage();
        await reachBattle(tester);
        var words = 0;
        while (words < 2 &&
            find.byKey(const Key('continue')).evaluate().isEmpty) {
          await tapAll(best());
          await tester.tapAndSettle(const Key('attack'));
          words++;
        }
        if (words == 2 && find.text('Ялалт!').evaluate().isNotEmpty) break;
      }
      await start(Progress(), seed: seed);
      await tester.play();
      await capture('map', '02 Аяллын зам');
      await tester.tapAndSettle(const Key('stage-1'));
      await capture('story', '03 Үлгэр');
      await tester.tapAndSettle(const Key('story-skip'));
      await capture('obstacle', '04 Саад');
      await tester.tapAndSettle(const Key('cipher'));
      await capture('obstacle_cipher', '04б Саад · шифр нээсэн');
      final run = tester.widget<ObstacleView>(find.byType(ObstacleView)).run;
      await tapAll(picksFor(run.planted, visibleTiles(tester))!);
      await capture('obstacle_word', '05 Саад · үг сонгосон');
      await tester.tapAndSettle(const Key('attack'));
      await capture('obstacle_solved', '06 Саад · давсан');

      await reachBattle(tester);
      await capture('battle', '07 Тулаан');
      await tapAll(best());
      await capture('battle_word', '08 Тулаан · үг сонгосон');
      await tester.tapAndSettle(const Key('attack'));
      await capture('battle_hit', '09 Тулаан · цохисон');
      await tapAll(best());
      await capture('battle_word2', '10 Тулаан · дараагийн үг');
      await tester.tapAndSettle(const Key('attack'));
      await capture('battle_won', '11 Тулаан · ялсан');
      await tester.tapAndSettle(const Key('continue'));
      await capture('outro', '12 Үлгэрийн төгсгөл');
      for (var i = 1; i < stages.first.tale.outro.length; i++) {
        await tester.tapAndSettle(const Key('story-next'));
      }
      await capture('outro_last', '12б Сургамжийн хуудас');
      await tester.tapAndSettle(const Key('read-full'));
      await capture('reader', '12в Бүтэн үлгэр');
      await tester.tapAndSettle(const Key('back'));
      await tester.tapAndSettle(const Key('story-skip'));
      await capture('victory', '13 Ялалт');
      await tester.tapAndSettle(const Key('to-map'));
      await capture('map_cleared', '13б Аяллын зам · дууссан үе');
      await tester.tapAndSettle(const Key('read-1'));
      await capture('reader_map', '13в Бүтэн үлгэр · зургаас');

      await start(Progress());
      await tester.tapAndSettle(const Key('account-home'));
      await capture('auth_signin', '22 Нэвтрэх');
      await tester.tapAndSettle(const Key('auth-toggle'));
      await capture('auth_register', '23 Бүртгүүлэх');
      {
        final auth = FakeAuth()..register('baatar@example.mn', 'secret1');
        await start(Progress(gold: 320), auth: auth);
        await tester.tapAndSettle(const Key('account-home'));
        await tester.enterText(
          find.byKey(const Key('auth-email')),
          'baatar@example.mn',
        );
        await tester.enterText(
          find.byKey(const Key('auth-password')),
          'secret1',
        );
        await tester.tapAndSettle(const Key('auth-submit'));
        await tester.tapAndSettle(const Key('home-shop'));
        await capture('shop_signed_in', '14б Хэрэглэл · нэвтэрсэн');
        await tester.tapAndSettle(const Key('back'));
        await tester.tapAndSettle(const Key('account-home'));
        await capture('auth_account', '24 Бүртгэл');
      }

      // A new player's first «Тоглох» (the screens above skip it).
      await start(Progress());
      await tester.tapAndSettle(const Key('play'));
      await capture('guide', '25 Заавар');

      await start(Progress());
      await tester.play();
      await openStage();
      await reachBattle(tester);
      for (
        var i = 0;
        i < 80 && find.byKey(const Key('continue')).evaluate().isEmpty;
        i++
      ) {
        await tester.tapAndSettle(const Key('shuffle'));
      }
      await tester.tapAndSettle(const Key('continue'));
      await capture('defeat', '15 Ялагдал');
    }

    await tester.runAsync(() async {
      const groups = {
        'journey': ['home', 'map', 'story', 'obstacle'],
        'battle': ['battle_word', 'battle_won', 'outro', 'victory'],
        'results': ['shop', 'defeat', 'rules', 'settings'],
        'chronicle': [
          'chronicle_map',
          'chronicle_story',
          'chronicle_obstacle',
          'chronicle_battle',
        ],
      };
      for (final theme in ['light', 'dark']) {
        for (final group in groups.entries) {
          await _strip([
            for (final id in group.value) 'docs/screenshots/$theme/$id.png',
          ], 'docs/screenshots/${theme}_${group.key}.png');
        }
      }
    });

    Map<String, String> hexes(Map<String, Color> colors) => {
      for (final e in colors.entries) e.key: _hex(e.value),
    };
    final design = {
      'width': _width,
      'height': _height,
      'colors': {
        'light': hexes(GameColors.light.named),
        'dark': hexes(GameColors.dark.named),
        'fixed': hexes({
          'parchment': AppColors.parchment,
          'parchmentDark': AppColors.parchmentDark,
          'ink': AppColors.ink,
          'inkSoft': AppColors.inkSoft,
          'red': AppColors.red,
          'gold': AppColors.gold,
          'goldLight': AppColors.goldLight,
          'blue': AppColors.blue,
          'green': AppColors.green,
          'shield': AppColors.shield,
          'tile': AppColors.tile,
          'tileEdge': AppColors.tileEdge,
          'rare': AppColors.rare,
          'disabled': AppColors.disabled,
          'cursed': AppColors.cursed,
          'white': AppColors.white,
        }),
      },
      'art': art.keys.toList(),
      'screens': [for (final screen in screens) _withoutBlanks(screen)],
    };
    Directory('tool/figma').createSync(recursive: true);
    File('tool/figma/design.json').writeAsStringSync(jsonEncode(design));
  });
}
