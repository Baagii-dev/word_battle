import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/progress.dart';

import 'shared/ui_driver.dart';
import 'support.dart';
import 'widget_test.dart' show loadFonts, start;

void main() {
  setUpAll(loadFonts);

  bool shows(Key key) => find.byKey(key).evaluate().isNotEmpty;

  group('the save', () {
    test('a new player has not seen the guide', () {
      expect(Progress().guideSeen, isFalse);
    });

    test('is kept in the save', () {
      final seen = Progress(guideSeen: true);
      final back = Progress.fromJson(
        jsonDecode(jsonEncode(seen.toJson())) as Map<String, dynamic>,
      );
      expect(back.guideSeen, isTrue);
      expect(Progress.fromJson(Progress().toJson()).guideSeen, isFalse);
    });

    test('an older save of someone who has played counts as seen', () {
      expect(Progress.fromJson({'xp': 20}).guideSeen, isTrue);
      expect(
        Progress.fromJson({
          'cleared': [1],
        }).guideSeen,
        isTrue,
      );
      expect(Progress.fromJson({'gold': 30}).guideSeen, isFalse);
      expect(
        Progress.fromJson({'xp': 20, 'guideSeen': false}).guideSeen,
        false,
      );
    });
  });

  testWidgets('the first «Тоглох» explains how to play, then opens the map', (
    tester,
  ) async {
    final state = await start(tester);
    expect(state.progress.guideSeen, isFalse);

    await tester.tapAndSettle(const Key('play'));
    expect(find.text('Яаж тоглох вэ?'), findsOneWidget);
    expect(shows(const Key('guide-step-1')), isTrue);
    expect(shows(const Key('stage-1')), isFalse, reason: 'not the map yet');

    await tester.scrollUntilVisible(find.byKey(const Key('guide-step-4')), 80);
    expect(find.text('Саадыг давж урагшил'), findsOneWidget);

    await tester.tapAndSettle(const Key('guide-start'));
    expect(shows(const Key('stage-1')), isTrue);
    expect(shows(const Key('guide-start')), isFalse);
  });

  testWidgets('afterwards «Тоглох» goes straight to the map', (tester) async {
    final store = MemoryStore();
    await start(tester, store: store);
    await tester.play();
    // Back from the map is home, not the guide.
    await tester.tapAndSettle(const Key('back'));
    expect(shows(const Key('play')), isTrue);

    await tester.tapAndSettle(const Key('play'));
    expect(shows(const Key('stage-1')), isTrue);
    expect(shows(const Key('guide-start')), isFalse);
    expect(store.value, contains('"guideSeen":true'));
  });

  testWidgets('leaving the guide by «Буцах» still counts as seen', (
    tester,
  ) async {
    final state = await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('back'));
    expect(state.progress.guideSeen, isTrue);

    await tester.tapAndSettle(const Key('play'));
    expect(shows(const Key('stage-1')), isTrue);
  });

  testWidgets('a player who has seen it never gets it again', (tester) async {
    await start(tester, progress: Progress(guideSeen: true));
    await tester.tapAndSettle(const Key('play'));
    expect(shows(const Key('stage-1')), isTrue);
    expect(find.text('Яаж тоглох вэ?'), findsNothing);
  });

  testWidgets('deleting the progress keeps what the player has read', (
    tester,
  ) async {
    final state = await start(tester);
    await tester.play();
    await state.reset();
    expect(state.progress.guideSeen, isTrue);
    expect(state.progress.cleared, isEmpty);
  });

  for (final (name, size, scale) in [
    ('small phone', const Size(320, 568), 1.0),
    ('large text', const Size(375, 667), 2.0),
    ('tablet', const Size(820, 1180), 1.0),
  ]) {
    testWidgets('the guide fits: $name', (tester) async {
      await start(tester, size: size, textScale: scale);
      await tester.tapAndSettle(const Key('play'));
      expect(tester.takeException(), isNull);
      // The button stays in view without scrolling.
      expect(
        tester.getRect(find.byKey(const Key('guide-start'))).bottom,
        lessThanOrEqualTo(size.height),
      );
      await tester.tapAndSettle(const Key('guide-start'));
      expect(shows(const Key('stage-1')), isTrue);
    });
  }
}
