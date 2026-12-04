import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/progress.dart';
import 'package:word_game/ui/battle_hero.dart';
import 'package:word_game/ui/story_art.dart';

import 'shared/ui_driver.dart';
import 'widget_test.dart' show loadFonts, start;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('every stage of both books is painted', () {
    expect(paintedStories.keys.toSet(), {for (final s in allStages) s.id});
    // The last page of the chronicle calls the reader, so he is there.
    expect(storyPicture(112, outro: true, page: 1)!.hero, isTrue);
  });

  test('each painted page exists, stays small and has its page', () async {
    for (final MapEntry(key: id, value: painted) in paintedStories.entries) {
      final tale = allStages.firstWhere((s) => s.id == id).tale;
      // The tales are generated: a page added or removed shows here.
      expect(painted.intro, tale.intro.length, reason: 'stage $id intro');
      expect(painted.outro, tale.outro.length, reason: 'stage $id outro');
      for (final (outro, count) in [
        (false, painted.intro),
        (true, painted.outro),
      ]) {
        for (var page = 0; page < count; page++) {
          final picture = storyPicture(id, outro: outro, page: page)!;
          final asset = picture.asset;
          // The words that glow are the ones the page speaks of.
          for (final word in picture.words) {
            expect(
              (outro ? tale.outro : tale.intro)[page],
              contains(word.text),
              reason: asset,
            );
          }
          final data = await rootBundle.load(asset);
          expect(
            data.lengthInBytes,
            inInclusiveRange(1000, 500 * 1024),
            reason: asset,
          );
        }
      }
    }
    expect(storyPicture(999, outro: false, page: 0), isNull);
    expect(storyPicture(1, outro: false, page: 4), isNull);
  });

  // The opening pages the hero stands in, by stage.
  for (final (stage, heroPages) in [
    (1, {4}),
    (2, {1, 5}),
    (3, {1, 5}),
    (4, {1, 5}),
    (5, {4}),
    (101, {1}),
    (102, {3}),
    (103, <int>{}),
    (104, <int>{}),
    (105, <int>{}),
    (106, <int>{}),
    (107, <int>{}),
    (108, <int>{}),
    (109, <int>{}),
    (110, <int>{}),
    (111, <int>{}),
    (112, <int>{}),
  ]) {
    testWidgets('every opening page of stage $stage shows its own picture', (
      tester,
    ) async {
      // The chronicle is the second book, counted from 101.
      final chapter = stage > 100;
      await start(
        tester,
        progress: Progress(
          cleared: {for (var i = chapter ? 101 : 1; i < stage; i++) i},
        ),
      );
      await tester.tapAndSettle(const Key('play'));
      if (chapter) await tester.tapAndSettle(const Key('book-chronicle'));
      await tester.tapAndSettle(Key('stage-$stage'));

      String shown() {
        final image = tester.widget<Image>(
          find
              .descendant(
                of: find.byKey(const Key('story-picture')),
                matching: find.byType(Image),
              )
              .first,
        );
        return (image.image as AssetImage).assetName;
      }

      final pages = paintedStories[stage]!.intro;
      for (var page = 1; page <= pages; page++) {
        expect(shown(), 'assets/images/story/story_${stage}_i$page.jpg');
        expect(
          find.byType(BattleHeroPicture),
          heroPages.contains(page) ? findsOneWidget : findsNothing,
          reason: 'page $page',
        );
        if (page < pages) await tester.tapAndSettle(const Key('story-next'));
      }
    });
  }
}
