// Runs on a real device or simulator with the bundled assets:
//   flutter test integration_test -d <device>
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:word_game/app.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/progress.dart';

import '../test/shared/ui_driver.dart';

/// Keeps the test away from the player's real save.
class _MemoryStore implements ProgressStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('loads the real assets and plays both books to the end', (
    tester,
  ) async {
    final watch = Stopwatch()..start();
    final loaded = await AppState.load(rootBundle, _MemoryStore());
    debugPrint('Assets loaded in ${watch.elapsedMilliseconds} ms');
    expect(loaded.dictionary.length, greaterThan(60000));

    final state = AppState(
      dictionary: loaded.dictionary,
      art: loaded.art,
      store: _MemoryStore(),
      random: Random(1),
      // A fully equipped hero: this checks the flow, not the balance.
      progress: Progress(
        gold: 500,
        xp: 600,
        owned: {for (final item in items) item.id},
      ),
    );
    for (final id in ['sword', 'helmet', 'mail', 'boots', 'amulet']) {
      state.progress.equip(itemById(id));
    }

    await tester.pumpWidget(WordGameApp(state: state));
    await tester.pumpAndSettle();
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    for (var stage = 1; stage <= 5; stage++) {
      await playStage(tester, state);
      expect(find.text('ЯЛАЛТ!'), findsOneWidget, reason: 'stage $stage');
      if (stage < 5) await tester.tapAndSettle(const Key('next-stage'));
    }
    expect(state.progress.cleared, {1, 2, 3, 4, 5});

    // Back on the map, all of the chronicle.
    await tester.tapAndSettle(const Key('to-map'));
    await tester.tapAndSettle(const Key('book-chronicle'));
    await tester.tapAndSettle(const Key('stage-101'));
    for (final chapter in chronicle) {
      await playStage(tester, state);
      expect(find.text('ЯЛАЛТ!'), findsOneWidget, reason: chapter.label);
      if (chapter != chronicle.last) {
        await tester.tapAndSettle(const Key('next-stage'));
      }
    }
    expect(state.progress.cleared, containsAll(chronicle.map((s) => s.id)));
  });

  testWidgets('saves to the device and reads it back', (tester) async {
    final store = PreferencesStore();
    final before = await store.read();
    await store.write('{"gold":77}');
    expect(await store.read(), '{"gold":77}');
    // Put the player's own save back.
    await store.write(before ?? '{}');
  });
}
