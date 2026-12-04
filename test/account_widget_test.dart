import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/account/progress_cloud.dart';
import 'package:word_game/app.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/progress.dart';

import 'shared/fake_account.dart';
import 'shared/ui_driver.dart';
import 'support.dart';

Future<void> loadFonts() async {
  final loader = FontLoader('Nunito');
  for (final weight in ['Regular', 'Bold', 'ExtraBold', 'Black']) {
    final bytes = File('assets/fonts/Nunito-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(loadFonts);
  final art = realArt();

  Future<(AppState, FakeAuth, FakeCloud)> start(
    WidgetTester tester, {
    Progress? progress,
    FakeAuth? auth,
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final fakeAuth = auth ?? (FakeAuth()..register('me@mn.mn', 'secret1'));
    final cloud = FakeCloud();
    final state = AppState(
      dictionary: realDictionary,
      art: art,
      store: MemoryStore(),
      progress: progress,
      random: Random(1),
      auth: fakeAuth,
      cloud: cloud,
      accountCache: MemoryAccountCache(),
      cloudWait: const Duration(milliseconds: 50),
    );
    await tester.pumpWidget(WordGameApp(state: state));
    await tester.pumpAndSettle();
    return (state, fakeAuth, cloud);
  }

  Future<void> signInThroughForm(
    WidgetTester tester, {
    String email = 'me@mn.mn',
    String password = 'secret1',
  }) async {
    await tester.enterText(find.byKey(const Key('auth-email')), email);
    await tester.enterText(find.byKey(const Key('auth-password')), password);
    await tester.tapAndSettle(const Key('auth-submit'));
  }

  bool shows(Key key) => find.byKey(key).evaluate().isNotEmpty;

  testWidgets('shop: a guest sees a sign-in banner instead of premium gear', (
    tester,
  ) async {
    await start(tester, progress: Progress(gold: 1000));
    await tester.tapAndSettle(const Key('home-shop'));

    // Weapon tab
    expect(shows(const Key('item-axe')), isTrue);
    expect(shows(const Key('item-sword')), isFalse);
    expect(find.text('Илд'), findsNothing);
    expect(shows(const Key('premium-locked')), isTrue);

    await tester.tapAndSettle(const Key('slot-armor'));
    expect(find.text('Хөө хуяг'), findsNothing);
    expect(shows(const Key('premium-locked')), isTrue);

    await tester.tapAndSettle(const Key('slot-charm'));
    expect(find.text('Хөөрөг'), findsNothing);
    expect(shows(const Key('premium-locked')), isTrue);

    // Nothing premium in these slots, so nothing to announce.
    await tester.tapAndSettle(const Key('slot-helmet'));
    expect(shows(const Key('premium-locked')), isFalse);
    await tester.tapAndSettle(const Key('slot-boots'));
    expect(shows(const Key('premium-locked')), isFalse);
  });

  testWidgets('signing in from the shop unlocks premium gear to buy', (
    tester,
  ) async {
    final (state, _, cloud) = await start(
      tester,
      progress: Progress(gold: 300),
    );
    await tester.tapAndSettle(const Key('home-shop'));
    await tester.tapAndSettle(const Key('shop-sign-in'));
    await signInThroughForm(tester);

    // Back in the shop, signed in.
    expect(state.signedIn, isTrue);
    expect(shows(const Key('premium-locked')), isFalse);
    expect(shows(const Key('item-sword')), isTrue);
    expect(find.text('Онцгой'), findsOneWidget);
    expect(find.text('Авах 300'), findsOneWidget);

    await tester.tapAndSettle(const Key('item-sword'));
    expect(state.progress.owned, {'sword'});
    expect(textOf(tester, 'gold'), '0');
    expect(textOf(tester, 'stat-Хүч'), '4');
    await tester.pump(const Duration(milliseconds: 20));
    expect(cloud.docs[state.user!.uid]!['owned'], ['sword']);
  });

  testWidgets('a premium item the player cannot afford stays disabled', (
    tester,
  ) async {
    final (state, auth, _) = await start(tester, progress: Progress(gold: 299));
    await state.signIn('me@mn.mn', 'secret1');
    await tester.pumpAndSettle();
    expect(auth.current, isNotNull);
    await tester.tapAndSettle(const Key('home-shop'));
    await tester.tapAndSettle(const Key('item-sword'));
    expect(state.progress.owned, isEmpty);
  });

  testWidgets('sign-in form: checks, server errors, create account', (
    tester,
  ) async {
    final (state, _, _) = await start(tester);
    await tester.tapAndSettle(const Key('account-home'));
    expect(find.text('Нэвтрэх'), findsWidgets);

    await tester.tapAndSettle(const Key('auth-submit'));
    expect(textOf(tester, 'auth-error'), contains('Имэйл'));

    await signInThroughForm(tester, password: '123');
    expect(textOf(tester, 'auth-error'), contains('6'));

    await signInThroughForm(tester, password: 'not-the-one');
    expect(textOf(tester, 'auth-error'), 'Имэйл эсвэл нууц үг буруу байна');
    expect(state.signedIn, isFalse);

    // Create an account that exists already, then a new one.
    await tester.tapAndSettle(const Key('auth-toggle'));
    expect(shows(const Key('auth-error')), isFalse);
    expect(find.text('Бүртгүүлэх'), findsWidgets);
    await signInThroughForm(tester);
    expect(textOf(tester, 'auth-error'), contains('аль хэдийн'));

    await signInThroughForm(tester, email: 'new@mn.mn', password: 'secret2');
    expect(state.user!.email, 'new@mn.mn');
    expect(shows(const Key('auth-email')), isFalse, reason: 'went back home');
  });

  testWidgets(
    'settings show who is signed in; signing out goes back to guest',
    (tester) async {
      final (state, _, _) = await start(tester, progress: Progress(gold: 61));
      await tester.tapAndSettle(const Key('settings'));
      expect(textOf(tester, 'account-status'), 'Нэвтрээгүй (зочин)');

      await tester.tapAndSettle(const Key('account'));
      await signInThroughForm(tester);
      expect(textOf(tester, 'account-status'), 'me@mn.mn');

      await tester.tapAndSettle(const Key('account'));
      expect(textOf(tester, 'auth-email-shown'), 'me@mn.mn');
      await tester.tapAndSettle(const Key('sign-out'));
      expect(textOf(tester, 'account-status'), 'Нэвтрээгүй (зочин)');
      expect(state.progress.gold, 61);

      await tester.tapAndSettle(const Key('back'));
      await tester.tapAndSettle(const Key('home-shop'));
      expect(shows(const Key('premium-locked')), isTrue);
    },
  );

  testWidgets('without a sign-in service the account screen says so', (
    tester,
  ) async {
    await start(tester, auth: FakeAuth(available: false));
    await tester.tapAndSettle(const Key('account-home'));
    expect(shows(const Key('auth-note')), isTrue);
    expect(shows(const Key('auth-submit')), isFalse);
  });

  for (final (name, size, scale) in [
    ('small phone', const Size(320, 568), 1.0),
    ('large text', const Size(375, 667), 2.0),
  ]) {
    testWidgets('account screens fit: $name', (tester) async {
      await start(tester, size: size, textScale: scale);
      await tester.tapAndSettle(const Key('account-home'));
      await tester.tapAndSettle(const Key('auth-submit')); // shows an error
      await tester.tapAndSettle(const Key('auth-toggle'));
      expect(tester.takeException(), isNull);
      await tester.tapAndSettle(const Key('back'));

      await tester.tapAndSettle(const Key('home-shop'));
      expect(shows(const Key('premium-locked')), isTrue);
      expect(tester.takeException(), isNull);
      // Below the items: on a small phone the player scrolls to it.
      await tester.ensureVisible(find.byKey(const Key('shop-sign-in')));
      await tester.pumpAndSettle();
      await tester.tapAndSettle(const Key('shop-sign-in'));
      await signInThroughForm(tester);
      expect(tester.takeException(), isNull);
      await tester.tapAndSettle(const Key('slot-armor'));
      expect(find.text('Онцгой'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tapAndSettle(const Key('back'));

      await tester.tapAndSettle(const Key('settings'));
      await tester.tapAndSettle(const Key('account'));
      expect(tester.takeException(), isNull);
    });
  }
}
