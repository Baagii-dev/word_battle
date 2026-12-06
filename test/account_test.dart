import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/account/auth_service.dart';
import 'package:word_game/account/firebase_account.dart';
import 'package:word_game/account/progress_cloud.dart';
import 'package:word_game/app_state.dart';
import 'package:word_game/game/data.dart';
import 'package:word_game/game/models.dart';
import 'package:word_game/game/progress.dart';

import 'shared/fake_account.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final art = realArt();
  const user = AppUser(uid: 'u1', email: 'a@b.mn');
  const premiumIds = {'sword', 'mail', 'snuff'};

  AppState make({
    FakeAuth? auth,
    FakeCloud? cloud,
    MemoryAccountCache? cache,
    MemoryStore? store,
    Progress? guest,
    AppUser? signedInAs,
  }) => AppState(
    dictionary: realDictionary,
    art: art,
    store: store ?? MemoryStore(),
    progress: guest,
    auth: auth ?? FakeAuth(),
    cloud: cloud ?? FakeCloud(),
    accountCache: cache ?? MemoryAccountCache(),
    cloudWait: const Duration(milliseconds: 50),
    user: signedInAs,
  );

  Item item(String id) => itemById(id);

  group('premium gear', () {
    test('the three strongest items are premium, dear and never rewards', () {
      expect({for (final i in items.where((i) => i.premium)) i.id}, premiumIds);
      final cheapest = items.where((i) => i.premium).map((i) => i.price).min;
      final dearestOrdinary = items
          .where((i) => !i.premium)
          .map((i) => i.price)
          .max;
      expect(cheapest, greaterThan(dearestOrdinary));
      for (final stage in allStages) {
        expect(premiumIds, isNot(contains(stage.rewardItemId)));
      }
    });

    test('a guest cannot see or buy premium gear', () {
      final state = make(guest: Progress(gold: 5000));
      for (final i in items) {
        expect(state.canSee(i), !i.premium, reason: i.id);
        expect(state.canBuy(i), !i.premium, reason: i.id);
      }
      expect(state.hidesPremium(Slot.weapon), isTrue);
      expect(state.hidesPremium(Slot.armor), isTrue);
      expect(state.hidesPremium(Slot.charm), isTrue);
      expect(state.hidesPremium(Slot.helmet), isFalse);
      expect(state.hidesPremium(Slot.boots), isFalse);
    });

    test('a signed-in player sees and can buy it with enough gold', () {
      final rich = make(signedInAs: user, guest: Progress(gold: 300));
      expect(rich.canSee(item('sword')), isTrue);
      expect(rich.canBuy(item('sword')), isTrue);
      expect(rich.hidesPremium(Slot.weapon), isFalse);

      final poor = make(signedInAs: user, guest: Progress(gold: 299));
      expect(poor.canBuy(item('sword')), isFalse);
    });

    test('gear a guest already owns stays visible and worn', () {
      final saved = Progress(owned: {'sword'})..equip(item('sword'));
      final state = make(guest: saved);
      expect(state.canSee(item('sword')), isTrue);
      expect(state.canSee(item('mail')), isFalse);
      expect(state.hidesPremium(Slot.weapon), isFalse);
      expect(state.progress.stats.strength, 4);
    });
  });

  group('sign-in checks', () {
    test('an empty email or a short password is refused before asking', () {
      expect(checkCredentials('', 'secret1'), isNotNull);
      expect(checkCredentials('nope', 'secret1'), isNotNull);
      expect(checkCredentials('a@b.mn', '12345'), contains('6'));
      expect(checkCredentials(' a@b.mn ', '123456'), isNull);
    });

    test('Firebase error codes become Mongolian messages', () {
      for (final code in [
        'invalid-email',
        'wrong-password',
        'user-not-found',
        'invalid-credential',
        'email-already-in-use',
        'weak-password',
        'network-request-failed',
        'too-many-requests',
        'user-disabled',
        'operation-not-allowed',
      ]) {
        expect(authMessage(code), isNot(contains('($code)')), reason: code);
      }
      expect(authMessage('something-new'), contains('(something-new)'));
    });
  });

  group('account and cloud', () {
    test(
      'a new account starts from the guest progress and uploads it',
      () async {
        final auth = FakeAuth();
        final cloud = FakeCloud();
        final cache = MemoryAccountCache();
        final state = make(
          auth: auth,
          cloud: cloud,
          cache: cache,
          guest: Progress(gold: 77, owned: {'axe'}),
        );
        await state.signUp(' me@mn.mn ', 'secret1');

        expect(state.signedIn, isTrue);
        expect(state.user!.email, 'me@mn.mn');
        expect(state.progress.gold, 77);
        expect(state.progress.owned, {'axe'});
        final uid = state.user!.uid;
        expect(cloud.docs[uid]!['gold'], 77);
        expect(cloud.docs[uid]!['savedAt'], greaterThan(0));
        expect(await cache.read(uid), isNotNull);
      },
    );

    test(
      'signing in brings the account back; the guest save is kept',
      () async {
        final auth = FakeAuth();
        final who = auth.register('me@mn.mn', 'secret1');
        final cloud = FakeCloud()
          ..docs[who.uid] = (Progress(gold: 500, savedAt: 5000)).toJson();
        final guest = Progress(gold: 40);
        final state = make(auth: auth, cloud: cloud, guest: guest);

        await state.signIn('me@mn.mn', 'secret1');
        expect(state.progress.gold, 500);

        await state.signOut();
        expect(state.signedIn, isFalse);
        expect(state.progress, same(guest));
        expect(state.progress.gold, 40);
        expect(auth.current, isNull);
      },
    );

    test('a wrong password is refused and nothing changes', () async {
      final auth = FakeAuth()..register('me@mn.mn', 'secret1');
      final state = make(auth: auth, guest: Progress(gold: 40));
      await expectLater(
        state.signIn('me@mn.mn', 'wrong-one'),
        throwsA(isA<AuthFailure>()),
      );
      expect(state.signedIn, isFalse);
      expect(state.progress.gold, 40);
    });

    test('newer progress on the device is sent, not overwritten', () async {
      final auth = FakeAuth();
      final who = auth.register('me@mn.mn', 'secret1');
      final cloud = FakeCloud()
        ..docs[who.uid] = Progress(gold: 500, savedAt: 1).toJson();
      final cache = MemoryAccountCache();
      await cache.write(
        who.uid,
        '{"gold":10,"savedAt":9999,"xp":0,"owned":[],"equipped":{},"cleared":[]}',
      );
      final state = make(auth: auth, cloud: cloud, cache: cache);

      await state.signIn('me@mn.mn', 'secret1');
      expect(state.progress.gold, 10);
      expect(cloud.docs[who.uid]!['gold'], 10);
    });

    test('offline: the device copy is used and nothing is lost', () async {
      final auth = FakeAuth();
      final who = auth.register('me@mn.mn', 'secret1');
      final cloud = FakeCloud()..offline = true;
      final cache = MemoryAccountCache();
      await cache.write(
        who.uid,
        '{"gold":10,"savedAt":9999,"xp":0,"owned":[],"equipped":{},"cleared":[]}',
      );
      final state = make(auth: auth, cloud: cloud, cache: cache);

      await state.signIn('me@mn.mn', 'secret1');
      expect(state.progress.gold, 10);
      expect(cloud.docs, isEmpty);

      cloud.offline = false; // the connection comes back
      await state.commit();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(cloud.docs[who.uid]!['gold'], 10);
    });

    test(
      'a database that never answers does not hang sign-in or sign-out',
      () async {
        final auth = FakeAuth();
        auth.register('me@mn.mn', 'secret1');
        final cloud = FakeCloud()..hang = true;
        final state = make(auth: auth, cloud: cloud, guest: Progress(gold: 40));

        await state
            .signIn('me@mn.mn', 'secret1')
            .timeout(const Duration(seconds: 2));
        expect(state.signedIn, isTrue);
        expect(state.progress.gold, 40);
        await state.signOut().timeout(const Duration(seconds: 6));
        expect(state.signedIn, isFalse);
      },
    );

    test('theme and sound belong to the device, not the account', () async {
      final auth = FakeAuth();
      auth.register('me@mn.mn', 'secret1');
      final store = MemoryStore();
      final state = make(auth: auth, store: store);

      await state.signIn('me@mn.mn', 'secret1');
      await state.setThemeMode(ThemeMode.dark);
      expect(store.value, contains('"theme":"dark"'));
      await state.signOut();
      expect(state.themeMode, ThemeMode.dark);
    });

    test('having read the guide belongs to the device too', () async {
      final auth = FakeAuth();
      final who = auth.register('me@mn.mn', 'secret1');
      // An account saved on another phone, where the guide was not read.
      final cloud = FakeCloud()
        ..docs[who.uid] = Progress(gold: 500, savedAt: 5000).toJson();
      final state = make(
        auth: auth,
        cloud: cloud,
        guest: Progress(guideSeen: true),
      );

      await state.signIn('me@mn.mn', 'secret1');
      expect(state.progress.gold, 500);
      expect(state.progress.guideSeen, isTrue);
      await state.signOut();
      expect(state.progress.guideSeen, isTrue);
    });

    test(
      'signing in again restores the account, signing out never deletes',
      () async {
        final auth = FakeAuth();
        auth.register('me@mn.mn', 'secret1');
        final cloud = FakeCloud();
        final state = make(auth: auth, cloud: cloud, guest: Progress(gold: 40));

        await state.signIn('me@mn.mn', 'secret1');
        state.progress.gold = 123;
        await state.commit();
        await state.signOut();
        expect(state.progress.gold, 40);

        await state.signIn('me@mn.mn', 'secret1');
        expect(state.progress.gold, 123);
      },
    );

    test(
      'resetting while signed in resets the account and its cloud copy',
      () async {
        final auth = FakeAuth();
        auth.register('me@mn.mn', 'secret1');
        final cloud = FakeCloud();
        final state = make(
          auth: auth,
          cloud: cloud,
          guest: Progress(gold: 400),
        );
        await state.signIn('me@mn.mn', 'secret1');

        await state.reset();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(state.signedIn, isTrue);
        expect(state.progress.gold, startingGold);
        expect(cloud.docs[state.user!.uid]!['gold'], startingGold);
      },
    );

    test('without a sign-in service the app stays a guest game', () async {
      final state = make(auth: FakeAuth(available: false));
      expect(state.auth.available, isFalse);
      await expectLater(
        const GuestAuth().signIn('a@b.mn', 'secret1'),
        throwsA(isA<AuthFailure>()),
      );
      expect(state.signedIn, isFalse);
    });

    test('the player who was signed in last time is signed in on start', () async {
      final auth = FakeAuth();
      final who = auth.register('me@mn.mn', 'secret1');
      auth.current = who;
      final cloud = FakeCloud()
        ..docs[who.uid] = Progress(gold: 999, savedAt: 9000000000000).toJson();
      final cache = MemoryAccountCache();
      await cache.write(
        who.uid,
        '{"gold":321,"savedAt":1,"xp":0,"owned":[],"equipped":{},"cleared":[]}',
      );

      final state = await AppState.load(
        rootBundle,
        MemoryStore(),
        auth: auth,
        cloud: cloud,
        accountCache: cache,
      );
      expect(state.signedIn, isTrue);
      expect(state.progress.gold, 321, reason: 'the device copy comes first');

      // The newer cloud copy arrives in the background.
      for (var i = 0; i < 50 && state.progress.gold != 999; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(state.progress.gold, 999);
    });
  });
}

extension on Iterable<int> {
  int get min => reduce((a, b) => a < b ? a : b);
  int get max => reduce((a, b) => a > b ? a : b);
}
