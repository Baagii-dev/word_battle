// Draws the app icon, the launch screen logo and docs/logo.png from the game's
// own art:
//   flutter test tool/make_icon_test.dart
//   swift tool/resize_icons.swift
// The first command writes assets/icon/*.png, the launch screen pictures of
// iOS and Android and docs/logo.png; the second cuts the icon into the sizes
// of each platform.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/ui/home_art.dart';
import 'package:word_game/ui/theme.dart';

import '../test/widget_test.dart' show loadFonts;

const _side = 1024.0;

/// The top of the hero cut-out, at its full resolution.
const _heroFile = 'tool/art/icon_hero.png';

/// How much of the cut-out's width and height the picture above holds.
const _heroSize = Size(692, 893);

/// An Android launcher only shows the middle of an adaptive icon.
const _adaptiveScale = 0.68;

Future<ui.Image> _load(WidgetTester tester, String path) async {
  late ui.Image image;
  await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
    image = (await codec.getNextFrame()).image;
  });
  return image;
}

/// Lays out [picture] and writes it once for every (path, scale) in [files].
/// Returns its size in logical pixels.
Future<Size> _write(
  WidgetTester tester,
  Widget picture,
  List<(String, double)> files,
) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(key: key, child: picture),
        ),
      ),
    ),
  );
  // The logo's sword is a painting: load it before taking the picture.
  await tester.runAsync(
    () => precacheImage(const AssetImage(logoSwordAsset), key.currentContext!),
  );
  await tester.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    for (final (path, scale) in files) {
      final image = await boundary.toImage(pixelRatio: scale);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path)
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    }
  });
  return boundary.size;
}

Widget _square(List<Widget> children) => SizedBox.square(
  dimension: _side,
  child: ClipRect(child: Stack(children: children)),
);

/// The evening sky, with the demon's eyes to the right of the hero's head.
/// [scale] shrinks the picture about the middle; it is large enough to fill
/// the square even so.
Widget _sky(ui.Image sky, {double scale = 1}) => _square([
  Positioned(
    left: _side / 2 + (-522 - _side / 2) * scale,
    top: _side / 2 + (-798 - _side / 2) * scale,
    width: 2360 * scale,
    height: 3540 * scale,
    child: RawImage(
      image: sky,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.high,
    ),
  ),
  const Positioned.fill(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x40070A1C), Color(0x0D070A1C), Color(0xBF070A1C)],
          stops: [0, 0.7, 1],
        ),
      ),
    ),
  ),
]);

/// The hero's face in a warm light and a letter tile: a word game.
Widget _figure(ui.Image hero) {
  const width = 1800.0;
  final height = width * _heroSize.height / _heroSize.width;
  final picture = RawImage(
    image: hero,
    fit: BoxFit.fill,
    filterQuality: FilterQuality.high,
  );
  Widget at(Widget child) => Positioned(
    left: -644,
    top: 12,
    width: width,
    height: height,
    child: child,
  );
  return _square([
    at(
      ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: ColorFiltered(
          colorFilter: const ColorFilter.mode(
            Color(0xCCFFB347),
            BlendMode.srcIn,
          ),
          child: picture,
        ),
      ),
    ),
    at(picture),
    Positioned(
      left: 590,
      top: 600,
      width: 280,
      height: 280,
      child: Transform.rotate(
        angle: -0.14,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF0C4), Color(0xFFEDB94E)],
            ),
            border: Border.all(color: const Color(0xFF8A5A22), width: 14),
            borderRadius: BorderRadius.circular(60),
            boxShadow: const [
              BoxShadow(color: Color(0xE6FFB02E), blurRadius: 70),
              BoxShadow(color: Color(0xFF5A3408), offset: Offset(0, 20)),
            ],
          ),
          child: Center(
            child: Text(
              'Ү',
              style: textStyle(
                188,
                weight: FontWeight.w900,
                color: const Color(0xFF3D2815),
                height: 1,
              ),
            ),
          ),
        ),
      ),
    ),
  ]);
}

void main() {
  setUpAll(loadFonts);

  testWidgets('app icon and logo', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(_side, _side);
    addTearDown(tester.view.reset);
    // Tests paint shadows as solid blocks unless told otherwise.
    debugDisableShadows = false;

    final sky = await _load(tester, homeBackdropAsset);
    final hero = await _load(tester, _heroFile);

    // The whole icon: iOS and older Android show it as it is, with no
    // transparency, and round the corners themselves.
    await _write(tester, _square([_sky(sky), _figure(hero)]), [
      ('assets/icon/icon.png', 1),
    ]);
    // The adaptive Android icon: the sky fills the back layer; the demon, the
    // hero and the tile shrink into the part that is always visible.
    await _write(tester, _sky(sky, scale: _adaptiveScale), [
      ('assets/icon/icon_background.png', 1),
    ]);
    await _write(
      tester,
      _square([Transform.scale(scale: _adaptiveScale, child: _figure(hero))]),
      [('assets/icon/icon_foreground.png', 1)],
    );

    // The launch screen: the logo alone, on the night colour of the platform.
    const logo = Padding(padding: EdgeInsets.all(16), child: GameLogo());
    const ios = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
    const android = 'android/app/src/main/res';
    final size = await _write(tester, logo, [
      ('$ios/LaunchImage.png', 1),
      ('$ios/LaunchImage@2x.png', 2),
      ('$ios/LaunchImage@3x.png', 3),
      for (final (density, scale) in [
        ('mdpi', 1.0),
        ('hdpi', 1.5),
        ('xhdpi', 2.0),
        ('xxhdpi', 3.0),
        ('xxxhdpi', 4.0),
      ])
        ('$android/drawable-$density/launch_logo.png', scale),
    ]);
    // LaunchScreen.storyboard names this size.
    debugPrint('launch logo: ${size.width} x ${size.height}');

    await _write(
      tester,
      // A whole number of pixels, so that no thin edge is left at the side.
      const SizedBox(
        width: 380,
        height: 340,
        child: ColoredBox(
          color: homeNight,
          child: Center(child: GameLogo()),
        ),
      ),
      [('docs/logo.png', 3)],
    );
    debugDisableShadows = true;
  });
}
