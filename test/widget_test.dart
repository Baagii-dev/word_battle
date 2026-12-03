import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/app.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/obstacle_run.dart';
import 'package:word_game/game/progress.dart';
import 'package:word_game/ui/theme.dart';

import 'shared/ui_driver.dart';
import 'support.dart';

/// Real fonts, so that text takes the same room as on a device.
Future<void> loadFonts() async {
  final loader = FontLoader('Nunito');
  for (final weight in ['Regular', 'Bold', 'ExtraBold', 'Black']) {
    final bytes = File('assets/fonts/Nunito-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<AppState> start(
  WidgetTester tester, {
  Progress? progress,
  Size size = const Size(393, 852),
  double textScale = 1,
  int seed = 1,
  MemoryStore? store,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final state = AppState(
    dictionary: realDictionary,
    art: realArt(),
    store: store ?? MemoryStore(),
    progress: progress,
    random: Random(seed),
  );
  await tester.pumpWidget(WordGameApp(state: state));
  await tester.pumpAndSettle();
  return state;
}

Progress veteran() =>
    Progress(
        gold: 500,
        xp: 600,
        owned: {for (final item in items) item.id},
        cleared: {1, 2, 3, 4},
      )
      ..equip(itemById('sword'))
      ..equip(itemById('helmet'))
      ..equip(itemById('mail'))
      ..equip(itemById('boots'))
      ..equip(itemById('amulet'));

void main() {
  setUpAll(loadFonts);

  testWidgets('home leads to the map, rules and shop', (tester) async {
    await start(tester);
    expect(find.text('ДОМОГ'), findsOneWidget);
    await tester.tapAndSettle(const Key('rules'));
    expect(find.text('Үг бүтээх'), findsOneWidget);
    await tester.tapAndSettle(const Key('back'));
    await tester.tapAndSettle(const Key('home-shop'));
    expect(find.text('Хэрэглэл'), findsOneWidget);
    await tester.tapAndSettle(const Key('back'));
    await tester.tapAndSettle(const Key('play'));
    expect(find.text('Аяллын зам'), findsOneWidget);
  });

  testWidgets('locked stages cannot be opened', (tester) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-2'));
    expect(find.text('Аяллын зам'), findsOneWidget);
    expect(find.byKey(const Key('attack')), findsNothing);
  });

  testWidgets('building, removing and rejecting a word', (tester) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await reachBattle(tester);
    expect(find.text('140 / 140'), findsOneWidget);
    await tester.tapAndSettle(const Key('tile-0'));
    await tester.tapAndSettle(const Key('tile-1'));
    expect(find.byKey(const Key('picked-1')), findsOneWidget);
    await tester.tapAndSettle(const Key('picked-0'));
    expect(find.byKey(const Key('picked-1')), findsNothing);
    // One letter is never a word.
    await tester.tapAndSettle(const Key('attack'));
    expect(textOf(tester, 'caption'), contains('3 үсэгтэй'));
    expect(find.text('140 / 140'), findsOneWidget);
    expect(find.text('100 / 100'), findsOneWidget);
    await tester.tapAndSettle(const Key('clear'));
    expect(find.byKey(const Key('picked-0')), findsNothing);
  });

  testWidgets('swapping and shuffling spend gold', (tester) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await reachBattle(tester);
    // 30 to start with and 5 for each of the four obstacles.
    expect(textOf(tester, 'gold'), '50');
    await tester.tapAndSettle(const Key('swap'));
    expect(textOf(tester, 'caption'), 'Солих үсгээ дарна уу');
    final before = visibleTiles(tester)[3];
    await tester.tapAndSettle(const Key('tile-3'));
    expect(textOf(tester, 'gold'), '45');
    expect(textOf(tester, 'message'), contains('Үсэг солилоо'));
    if (!textOf(tester, 'message').contains('шинэчлэгдлээ')) {
      expect(visibleTiles(tester)[3], isNot(before));
    }
    for (final left in ['30', '15', '0']) {
      await tester.tapAndSettle(const Key('shuffle'));
      expect(textOf(tester, 'gold'), left);
    }
    // Now 15 cannot be paid: the shuffle is offered for free.
    expect(find.text('Холих · үнэгүй'), findsOneWidget);
  });

  testWidgets('leaving a stage asks first and saves nothing', (tester) async {
    final state = await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await reachBattle(tester);
    await tester.tapAndSettle(const Key('shuffle'));
    await tester.tapAndSettle(const Key('back'));
    expect(find.text('Үеэс гарах уу?'), findsOneWidget);
    await tester.tap(find.text('Үлдэх'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('attack')), findsOneWidget);
    await tester.tapAndSettle(const Key('back'));
    await tester.tapAndSettle(const Key('leave'));
    expect(find.text('Аяллын зам'), findsOneWidget);
    expect(state.progress.gold, 30);
  });

  testWidgets('defeat keeps progress and offers a retry', (tester) async {
    final state = await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await reachBattle(tester);
    for (
      var i = 0;
      i < 80 && find.byKey(const Key('continue')).evaluate().isEmpty;
      i++
    ) {
      await tester.tapAndSettle(const Key('shuffle'));
    }
    await tester.tapAndSettle(const Key('continue'));
    expect(find.text('ЯЛАГДЛАА'), findsOneWidget);
    expect(state.progress.gold, 30);
    expect(state.progress.xp, 0);
    expect(state.progress.cleared, isEmpty);
    await tester.tapAndSettle(const Key('retry'));
    expect(find.byKey(const Key('story-text')), findsNothing);
    expect(find.text('Өндөр хад'), findsOneWidget);
    expect(textOf(tester, 'gold'), '30', reason: 'back to the start');
    await reachBattle(tester);
    expect(find.text('100 / 100'), findsOneWidget);
  });

  testWidgets('a tale is told page by page and can be left freely', (
    tester,
  ) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    final pages = stages.first.tale.intro;
    for (final (i, page) in pages.indexed) {
      expect(textOf(tester, 'story-text'), page);
      if (i < pages.length - 1) {
        await tester.tapAndSettle(const Key('story-next'));
      }
    }
    expect(find.text('Замд гарах'), findsOneWidget);
    // Nothing has been played yet, so going back needs no question.
    await tester.tapAndSettle(const Key('back'));
    expect(find.text('Аяллын зам'), findsOneWidget);
    await tester.tapAndSettle(const Key('stage-1'));
    for (var i = 0; i < pages.length; i++) {
      await tester.tapAndSettle(const Key('story-next'));
    }
    expect(find.text('Өндөр хад'), findsOneWidget);
    expect(find.byKey(const Key('sentence')), findsOneWidget);
  });

  /// The words of the obstacle's sentence that are drawn in bold.
  List<String> highlighted(WidgetTester tester) {
    final rich = tester.widget<RichText>(
      find.descendant(
        of: find.byKey(const Key('sentence')),
        matching: find.byType(RichText),
      ),
    );
    final words = <String>[];
    rich.text.visitChildren((span) {
      if (span is TextSpan && span.style?.fontWeight == FontWeight.w900) {
        words.add(span.text!);
      }
      return true;
    });
    return words;
  }

  testWidgets('the cipher shows the answer in the sentence for coins', (
    tester,
  ) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await tester.tapAndSettle(const Key('story-skip'));
    // The player has to find the word in the plain sentence.
    expect(find.text('30'), findsOneWidget);
    expect(highlighted(tester), isEmpty);
    expect(find.text('Шифр · $cipherCost зоос'), findsOneWidget);
    await tester.tapAndSettle(const Key('cipher'));
    expect(highlighted(tester), ['алх']);
    expect(find.text('${30 - cipherCost}'), findsOneWidget);
    // It is paid for once.
    expect(find.text('Шифр нээгдсэн'), findsOneWidget);
    await tester.tapAndSettle(const Key('cipher'));
    expect(find.text('${30 - cipherCost}'), findsOneWidget);
    // The word is still built from the tiles.
    await solveObstacle(tester);
    expect(find.text('Саадыг давлаа!'), findsOneWidget);
  });

  testWidgets('without coins the cipher stays closed', (tester) async {
    await start(tester, progress: Progress(gold: cipherCost - 1));
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await tester.tapAndSettle(const Key('story-skip'));
    await tester.tapAndSettle(const Key('cipher'));
    expect(highlighted(tester), isEmpty);
    expect(find.text('${cipherCost - 1}'), findsOneWidget);
  });

  testWidgets('the closing pages end with the moral; the win is kept', (
    tester,
  ) async {
    final state = await start(tester, progress: veteran()..cleared.clear());
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await reachBattle(tester);
    for (
      var i = 0;
      i < 60 && find.byKey(const Key('continue')).evaluate().isEmpty;
      i++
    ) {
      await playTurn(tester, state);
    }
    await tester.tapAndSettle(const Key('continue'));
    expect(find.text('Үлгэрийн төгсгөл'), findsOneWidget);
    expect(state.progress.cleared, {1}, reason: 'saved before the pages');
    for (var i = 1; i < stages.first.tale.outro.length; i++) {
      await tester.tapAndSettle(const Key('story-next'));
    }
    expect(find.text('Сургамж: ${stages.first.tale.moral}'), findsOneWidget);
    await tester.tapAndSettle(const Key('story-next'));
    expect(find.text('ЯЛАЛТ!'), findsOneWidget);
  });

  testWidgets('hints are free and run out after three', (tester) async {
    await start(tester);
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await reachBattle(tester);
    for (var left = 2; left >= 0; left--) {
      await tester.tapAndSettle(const Key('hint-button'));
      expect(textOf(tester, 'message'), startsWith('Санамж: '));
      expect(find.text('Санамж · $left'), findsOneWidget);
    }
    expect(find.text('100 / 100'), findsOneWidget, reason: 'no enemy turn');
    expect(textOf(tester, 'gold'), '50');
    await tester.tap(find.byKey(const Key('hint-button')));
    await tester.pumpAndSettle();
    expect(find.text('Санамж · 0'), findsOneWidget);
  });

  testWidgets('settings switch sound and vibration and reset the game', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        // Buttons click on their own; only the game's feedback is counted.
        final what = '${call.method} ${call.arguments}';
        if (what.contains('alert') || what.contains('Impact')) {
          calls.add(what);
        }
        return null;
      },
    );
    final state = await start(tester, progress: veteran()..cleared.clear());
    Future<void> rejectAWord() async {
      await tester.tapAndSettle(const Key('tile-0'));
      await tester.tapAndSettle(const Key('attack'));
    }

    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await tester.tapAndSettle(const Key('story-skip'));
    await rejectAWord();
    expect(calls, [
      'SystemSound.play SystemSoundType.alert',
      'HapticFeedback.vibrate HapticFeedbackType.lightImpact',
    ]);
    await tester.tapAndSettle(const Key('back'));
    await tester.tapAndSettle(const Key('leave'));
    await tester.tapAndSettle(const Key('back'));

    await tester.tapAndSettle(const Key('settings'));
    await tester.tapAndSettle(const Key('sound'));
    await tester.tapAndSettle(const Key('haptics'));
    expect(state.progress.sound, isFalse);
    expect(state.progress.haptics, isFalse);
    await tester.tapAndSettle(const Key('back'));
    calls.clear();
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await tester.tapAndSettle(const Key('story-skip'));
    await rejectAWord();
    expect(calls, isEmpty);
    await tester.tapAndSettle(const Key('back'));
    await tester.tapAndSettle(const Key('leave'));
    await tester.tapAndSettle(const Key('back'));

    await tester.tapAndSettle(const Key('settings'));
    await tester.tapAndSettle(const Key('reset'));
    await tester.tapAndSettle(const Key('reset-confirm'));
    expect(state.progress.gold, 30);
    expect(state.progress.owned, isEmpty);
    expect(state.progress.sound, isFalse, reason: 'settings survive a reset');
  });

  testWidgets('shop: buy, take off and put on', (tester) async {
    final store = MemoryStore();
    final state = await start(tester, store: store);
    await tester.tapAndSettle(const Key('home-shop'));
    expect(textOf(tester, 'stat-Хүч'), '1');
    await tester.tapAndSettle(const Key('item-axe'));
    expect(textOf(tester, 'stat-Хүч'), '2');
    expect(textOf(tester, 'gold'), '0');
    expect(store.value, contains('axe'));
    await tester.tapAndSettle(const Key('item-axe'));
    expect(textOf(tester, 'stat-Хүч'), '1');
    await tester.tapAndSettle(const Key('item-axe'));
    expect(textOf(tester, 'stat-Хүч'), '2');
    // Cannot afford the bow.
    await tester.tapAndSettle(const Key('item-bow'));
    expect(state.progress.owned, {'axe'});
    await tester.tapAndSettle(const Key('slot-helmet'));
    expect(find.text('Төмөр дуулга'), findsOneWidget);
  });

  testWidgets('obstacle: a wrong word shows a message, hints follow', (
    tester,
  ) async {
    await start(tester, progress: Progress(cleared: {1}));
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-2'));
    await tester.tapAndSettle(const Key('story-skip'));
    expect(find.text('Цангаа'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tapAndSettle(const Key('tile-0'));
      await tester.tapAndSettle(const Key('attack'));
      expect(textOf(tester, 'caption'), contains('тус болсонгүй'));
    }
    expect(find.byKey(const Key('hint')), findsOneWidget);
  });

  testWidgets('the chronicle: choose the book, play chapter 1, copy links', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    final state = await start(tester, progress: veteran()..cleared.clear());
    await tester.tapAndSettle(const Key('play'));
    expect(find.byKey(const Key('stage-101')), findsNothing);
    await tester.tapAndSettle(const Key('book-chronicle'));
    expect(find.byKey(const Key('stage-1')), findsNothing);
    expect(find.textContaining('Сорилт: Хатуу өвөл'), findsOneWidget);
    await tester.tapAndSettle(const Key('stage-101'));
    expect(find.text('1-р бүлэг'), findsOneWidget);
    await tester.tapAndSettle(const Key('story-skip'));
    expect(find.text('Эвийн сургаал'), findsOneWidget);
    await reachBattle(tester);
    expect(find.text('Хатуу өвөл'), findsOneWidget);
    for (
      var i = 0;
      i < 60 && find.byKey(const Key('continue')).evaluate().isEmpty;
      i++
    ) {
      await playTurn(tester, state);
    }
    await tester.tapAndSettle(const Key('continue'));
    expect(find.text('Бүлгийн төгсгөл'), findsOneWidget);
    final chapter = chronicle.first;
    for (var i = 1; i < chapter.tale.outro.length; i++) {
      await tester.tapAndSettle(const Key('story-next'));
    }
    for (final key in ['copy-source', 'copy-video']) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tapAndSettle(Key(key));
    }
    expect(copied, [chapter.source, chapter.video]);
    expect(find.text('Хуулсан'), findsNWidgets(2));
    await tester.tapAndSettle(const Key('story-next'));
    expect(find.textContaining('1-р бүлэг:'), findsOneWidget);
    expect(find.byKey(const Key('next-stage')), findsOneWidget);
    expect(state.progress.cleared, {101});
    await tester.tapAndSettle(const Key('to-map'));
    // The book stays open, and the tales are as they were.
    expect(find.textContaining('Сургамж:'), findsOneWidget);
    await tester.tapAndSettle(const Key('book-tales'));
    expect(state.progress.isUnlocked(stages[1]), isFalse);
  });

  testWidgets('the last page opens the whole tale as one text', (tester) async {
    final state = await start(tester, progress: veteran()..cleared.clear());
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    await reachBattle(tester);
    for (
      var i = 0;
      i < 60 && find.byKey(const Key('continue')).evaluate().isEmpty;
      i++
    ) {
      await playTurn(tester, state);
    }
    await tester.tapAndSettle(const Key('continue'));
    final tale = stages.first.tale;
    for (var i = 1; i < tale.outro.length; i++) {
      expect(find.byKey(const Key('read-full')), findsNothing);
      await tester.tapAndSettle(const Key('story-next'));
    }
    await tester.ensureVisible(find.byKey(const Key('read-full')));
    await tester.tapAndSettle(const Key('read-full'));
    expect(find.text('Бүтэн үлгэр'), findsOneWidget);
    // Every paragraph is there, in order, with the brackets gone.
    final shown = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(const Key('reader')),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data ?? t.textSpan!.toPlainText())
        .toList();
    expect(shown, [
      tale.title,
      tale.subtitle,
      'Эхлэл',
      ...tale.intro,
      'Замд',
      for (final p in tale.paths) p.replaceAll('[', '').replaceAll(']', ''),
      'Төгсгөл',
      ...tale.outro,
      'Сургамж: ${tale.moral}',
    ]);
    // Back returns to the same page, and the stage still ends as before.
    await tester.tapAndSettle(const Key('back'));
    expect(textOf(tester, 'story-text'), tale.outro.last);
    await tester.tapAndSettle(const Key('story-next'));
    expect(find.text('ЯЛАЛТ!'), findsOneWidget);
  });

  testWidgets('a finished stage can be read again from the map', (
    tester,
  ) async {
    await start(tester, progress: Progress(cleared: {1, 101}));
    await tester.tapAndSettle(const Key('play'));
    // Only finished stories: the others would give their words away.
    expect(find.byKey(const Key('read-1')), findsOneWidget);
    expect(find.byKey(const Key('read-2')), findsNothing);
    await tester.tapAndSettle(const Key('read-1'));
    expect(find.text('Бүтэн үлгэр'), findsOneWidget);
    expect(find.text(stages.first.tale.intro.first), findsOneWidget);
    await tester.tapAndSettle(const Key('back'));
    expect(find.text('Аяллын зам'), findsOneWidget);

    await tester.tapAndSettle(const Key('book-chronicle'));
    expect(find.byKey(const Key('read-102')), findsNothing);
    await tester.tapAndSettle(const Key('read-101'));
    expect(find.text('Бүлгийн товч өгүүлэл'), findsOneWidget);
    expect(find.text(chronicle.first.tale.outro.last), findsOneWidget);
    await tester.tapAndSettle(const Key('back'));
    // The rest of the card still starts the stage.
    await tester.tap(find.text('1. ${chronicle.first.name}'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('story-text')), findsOneWidget);
  });

  testWidgets('a whole game from the first stage to the last', (tester) async {
    // A well equipped hero, so the run tests the flow rather than the balance.
    final state = await start(tester, progress: veteran()..cleared.clear());
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('stage-1'));
    for (var stage = 1; stage <= 5; stage++) {
      await playStage(tester, state);
      expect(find.text('ЯЛАЛТ!'), findsOneWidget, reason: 'stage $stage');
      expect(state.progress.cleared, contains(stage));
      if (stage < 5) await tester.tapAndSettle(const Key('next-stage'));
    }
    expect(find.text('Бүх үлгэрийг аварсан баатар!'), findsOneWidget);
    expect(find.byKey(const Key('next-stage')), findsNothing);
    await tester.tapAndSettle(const Key('to-map'));
    expect(find.textContaining('Сургамж:'), findsWidgets);
  });

  testWidgets('all twelve chapters, one after another', (tester) async {
    final state = await start(tester, progress: veteran()..cleared.clear());
    await tester.tapAndSettle(const Key('play'));
    await tester.tapAndSettle(const Key('book-chronicle'));
    await tester.tapAndSettle(const Key('stage-101'));
    for (final stage in chronicle) {
      await playStage(tester, state);
      expect(find.text('ЯЛАЛТ!'), findsOneWidget, reason: stage.label);
      expect(state.progress.cleared, contains(stage.id));
      if (stage != chronicle.last) {
        expect(find.textContaining('${stage.label}:'), findsOneWidget);
        await tester.tapAndSettle(const Key('next-stage'));
      }
    }
    expect(find.text('Нууц товчоог бүтэн туулсан баатар!'), findsOneWidget);
    expect(find.byKey(const Key('next-stage')), findsNothing);
    // The tales keep their own order.
    expect(state.progress.isUnlocked(stages[1]), isFalse);
  });

  testWidgets('the theme button switches light and dark and is remembered', (
    tester,
  ) async {
    final store = MemoryStore();
    final state = await start(tester, store: store);
    Color background() =>
        Theme.of(tester.element(find.byKey(const Key('play'))))
            .scaffoldBackgroundColor;

    // No choice yet: the app follows the phone (light here).
    expect(textOf(tester, 'theme-label'), 'Гэрэл');
    expect(background(), GameColors.light.background);
    await tester.tapAndSettle(const Key('theme'));
    expect(textOf(tester, 'theme-label'), 'Харанхуй');
    expect(background(), GameColors.dark.background);
    expect(store.value, contains('"theme":"dark"'));

    // The choice is read back by the next launch and survives a reset.
    final restored = Progress.fromJson(
      jsonDecode(store.value!) as Map<String, dynamic>,
    );
    expect(restored.theme, 'dark');
    await state.reset();
    expect(state.themeMode, ThemeMode.dark);

    // Only two modes: the next tap goes back to light, never to «Систем».
    await tester.tapAndSettle(const Key('theme'));
    expect(textOf(tester, 'theme-label'), 'Гэрэл');
    expect(background(), GameColors.light.background);
    await tester.tapAndSettle(const Key('theme'));
    expect(textOf(tester, 'theme-label'), 'Харанхуй');
    expect(find.text('Систем'), findsNothing);
  });

  testWidgets('«system» follows the phone', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await start(tester);
    expect(
      Theme.of(tester.element(find.byKey(const Key('play'))))
          .scaffoldBackgroundColor,
      GameColors.dark.background,
    );
    expect(textOf(tester, 'theme-label'), 'Харанхуй');
    // The first tap leaves the dark phone setting for light.
    await tester.tapAndSettle(const Key('theme'));
    expect(textOf(tester, 'theme-label'), 'Гэрэл');
  });

  // Any RenderFlex overflow fails these.
  for (final (name, size, scale) in [
    ('small phone', const Size(320, 568), 1.0),
    ('iPhone SE', const Size(375, 667), 1.0),
    ('large text', const Size(375, 667), 2.0),
    ('large phone', const Size(430, 932), 1.0),
    ('tablet', const Size(820, 1180), 1.0),
  ]) {
    for (final theme in ['light', 'dark']) {
      testWidgets('every screen fits: $name, $theme', (tester) async {
        final state = await start(
          tester,
          size: size,
          textScale: scale,
          progress: veteran()..theme = theme,
        );
        await tester.tapAndSettle(const Key('rules'));
        await tester.tapAndSettle(const Key('back'));
        await tester.tapAndSettle(const Key('home-shop'));
        await tester.tapAndSettle(const Key('back'));
        await tester.tapAndSettle(const Key('settings'));
        await tester.tapAndSettle(const Key('back'));
        await tester.tapAndSettle(const Key('play'));
        for (var stage = 5; stage >= 1; stage--) {
          await tester.scrollUntilVisible(find.byKey(Key('stage-$stage')), 80);
          await tester.ensureVisible(find.byKey(Key('stage-$stage')));
          await tester.pumpAndSettle();
          await tester.tapAndSettle(Key('stage-$stage'));
          for (var i = 0; i < stages[stage - 1].tale.intro.length; i++) {
            await tester.tapAndSettle(const Key('story-next'));
          }
          await tester.tapAndSettle(const Key('tile-0'));
          await tester.tapAndSettle(const Key('attack'));
          await reachBattle(tester);
          await tester.tapAndSettle(const Key('hint-button'));
          await playStage(tester, state);
          await tester.tapAndSettle(const Key('to-map'));
          await tester.drag(find.byType(ListView), const Offset(0, 2000));
          await tester.pumpAndSettle();
        }
        await tester.tapAndSettle(const Key('book-chronicle'));
        for (final chapter in chronicle) {
          final card = Key('stage-${chapter.id}');
          await tester.scrollUntilVisible(find.byKey(card), 80);
          await tester.ensureVisible(find.byKey(card));
          await tester.pumpAndSettle();
          await tester.tapAndSettle(card);
          for (var i = 0; i < chapter.tale.intro.length; i++) {
            await tester.tapAndSettle(const Key('story-next'));
          }
          await tester.tapAndSettle(const Key('tile-0'));
          await tester.tapAndSettle(const Key('attack'));
          await reachBattle(tester);
          for (
            var i = 0;
            i < 80 && find.byKey(const Key('continue')).evaluate().isEmpty;
            i++
          ) {
            await playTurn(tester, state);
          }
          await tester.tapAndSettle(const Key('continue'));
          for (var i = 1; i < chapter.tale.outro.length; i++) {
            await tester.tapAndSettle(const Key('story-next'));
          }
          await tester.ensureVisible(find.byKey(const Key('read-full')));
          await tester.tapAndSettle(const Key('read-full'));
          await tester.drag(
            find.byKey(const Key('reader')),
            const Offset(0, -4000),
          );
          await tester.pumpAndSettle();
          await tester.tapAndSettle(const Key('back'));
          await tester.tapAndSettle(const Key('story-next'));
          await tester.tapAndSettle(const Key('to-map'));
          expect(state.progress.cleared, contains(chapter.id));
        }
      });
    }
  }
}
