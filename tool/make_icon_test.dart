// Draws the app icon from the game's own hero art:
//   flutter test tool/make_icon_test.dart
//   swift tool/resize_icons.swift
// The first command writes assets/icon/*.png, the second cuts them into the
// sizes of the Android, iOS and web projects.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/ui/svg_art.dart';

import '../test/support.dart';

const _size = 1024.0;
const _night = Color(0xFF1F2A44);
const _gold = Color(0xFFE9B44C);

/// The hero in his helmet, with the sword.
const _layers = ['hero', 'gear_helmet', 'gear_sword'];

Future<void> _write(WidgetTester tester, Widget icon, String path) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ArtScope(
        library: realArt(),
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox.square(dimension: _size, child: icon),
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('app icon', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(_size, _size);
    addTearDown(tester.view.reset);
    Directory('assets/icon').createSync(recursive: true);

    // The whole icon: iOS and older Android show it as it is, with no
    // transparency, and round the corners themselves.
    await _write(
      tester,
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2B3A63), _night],
          ),
        ),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF55648C),
              border: Border.fromBorderSide(
                BorderSide(color: _gold, width: 22),
              ),
            ),
            child: SizedBox.square(
              dimension: _size * 0.8,
              child: Center(
                child: ArtView.layered(_layers, size: _size * 0.72),
              ),
            ),
          ),
        ),
      ),
      'assets/icon/icon.png',
    );

    // The adaptive Android icon: only the middle two thirds is always visible,
    // so the hero stays inside it and the background colour is set separately.
    await _write(
      tester,
      Center(child: ArtView.layered(_layers, size: _size * 0.6)),
      'assets/icon/icon_foreground.png',
    );
  });
}
