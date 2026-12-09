import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/game/chronicle.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/progress.dart';
import 'package:word_game/links.dart';

import 'shared/ui_driver.dart';
import 'widget_test.dart' show loadFonts, start;

void main() {
  setUpAll(loadFonts);

  final opened = <String>[];
  final copied = <String>[];

  void mockLinks(WidgetTester tester, {required bool canOpen}) {
    opened.clear();
    copied.clear();
    final original = openLink;
    openLink = (url) async {
      opened.add(url);
      return canOpen;
    };
    addTearDown(() => openLink = original);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  group('the chronicle points to the whole book', () {
    final chapter = chronicle.first;

    testWidgets('the card of a finished chapter has an honest read button and '
        'a podcast', (tester) async {
      mockLinks(tester, canOpen: true);
      await start(tester, progress: Progress(cleared: {1, 101}));
      await tester.play();
      // The tales are told in full: no podcast there.
      expect(find.byKey(const Key('podcast-1')), findsNothing);
      await tester.tapAndSettle(const Key('book-chronicle'));
      expect(find.text('Товч өгүүлэл'), findsOneWidget);
      expect(find.text('Подкаст'), findsOneWidget);
      expect(find.textContaining('бүтнээр'), findsNothing);
      // Only a finished chapter: the others are not read yet.
      expect(find.byKey(const Key('podcast-102')), findsNothing);
      await tester.tapAndSettle(const Key('podcast-101'));
      expect(opened, [chapter.video]);
      expect(copied, isEmpty);
    });

    testWidgets('the summary says it is one, and links to the text and the '
        'talks', (tester) async {
      mockLinks(tester, canOpen: true);
      await start(tester, progress: Progress(cleared: {1, 101}));
      await tester.play();
      await tester.tapAndSettle(const Key('book-chronicle'));
      await tester.tapAndSettle(const Key('read-101'));
      expect(find.text('Бүлгийн товч өгүүлэл'), findsOneWidget);
      for (final key in ['open-reader-source', 'open-reader-video']) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.tapAndSettle(Key(key));
      }
      expect(find.byKey(const Key('reader-note')), findsOneWidget);
      expect(opened, [chapter.source, chapter.video]);
    });

    testWidgets('a tale is whole, so its page has no such links', (
      tester,
    ) async {
      mockLinks(tester, canOpen: true);
      await start(tester, progress: Progress(cleared: {1, 101}));
      await tester.play();
      await tester.tapAndSettle(const Key('read-1'));
      expect(find.text('Бүтэн үлгэр'), findsOneWidget);
      expect(find.byKey(const Key('reader-note')), findsNothing);
      expect(find.byKey(const Key('open-reader-source')), findsNothing);
    });

    testWidgets('when nothing can open the address it is copied', (
      tester,
    ) async {
      mockLinks(tester, canOpen: false);
      await start(tester, progress: Progress(cleared: {1, 101}));
      await tester.play();
      await tester.tapAndSettle(const Key('book-chronicle'));
      await tester.tapAndSettle(const Key('podcast-101'));
      expect(copied, [chapter.video]);
      await tester.tapAndSettle(const Key('read-101'));
      await tester.ensureVisible(find.byKey(const Key('open-reader-source')));
      await tester.tapAndSettle(const Key('open-reader-source'));
      expect(copied, [chapter.video, chapter.source]);
      expect(find.text('Хуулсан'), findsOneWidget);
    });

    testWidgets('the summary says which part of the series to start with', (
      tester,
    ) async {
      mockLinks(tester, canOpen: true);
      await start(tester, progress: Progress(cleared: {1, 101}));
      await tester.play();
      await tester.tapAndSettle(const Key('book-chronicle'));
      await tester.tapAndSettle(const Key('read-101'));
      await tester.ensureVisible(find.byKey(const Key('open-reader-video')));
      expect(find.text('Хааны бага нас · #1–#3'), findsOneWidget);
    });

    test('a chapter starts with the talks of its time of the Khan\'s life', () {
      expect(
        [for (final stage in chronicle) chapterTalk(stage.number).first],
        [1, 1, 4, 4, 10, 10, 10, 10, 19, 19, 19, 25],
      );
      expect(chronicle[2].videoNote, 'Хааны залуу нас · #4–#9');
      expect(chronicle[11].video, chapterTalk(12).url);
    });

    test(
      'the paragraphs each chapter starts with are the ones it tells of',
      () {
        for (final stage in chronicle) {
          expect(
            stage.tale.subtitle,
            startsWith('§ ${chapterStart[stage.number - 1]}–'),
          );
        }
      },
    );

    test('the parts of the series follow each other, all 41 episodes', () {
      expect(talks.first.first, 1);
      expect(talks.last.last, 41);
      for (var i = 1; i < talks.length; i++) {
        expect(talks[i].first, talks[i - 1].last + 1);
        expect(talks[i].from, greaterThan(talks[i - 1].from));
      }
      for (final talk in talks) {
        expect(
          talk.url,
          matches(r'^https://www\.youtube\.com/watch\?v=[\w-]{11}&list=PL\w+$'),
        );
      }
    });

    test('every chapter has a text and a talk to open', () {
      for (final stage in chronicle) {
        expect(stage.source, startsWith('https://'));
        expect(stage.video, startsWith('https://www.youtube.com/'));
      }
    });
  });
}
