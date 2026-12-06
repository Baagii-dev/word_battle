// Loaded content and the saved progress, shared by all screens.
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account/auth_service.dart';
import 'account/progress_cloud.dart';
import 'game/data.dart';
import 'game/dictionary.dart';
import 'game/models.dart';
import 'game/progress.dart';
import 'ui/svg_art.dart';

const _saveKey = 'progress';

/// How long to wait for the network before carrying on with the copy that is
/// already on the device. Firestore never fails while offline, it just waits.
const defaultCloudWait = Duration(seconds: 8);

abstract class ProgressStore {
  Future<String?> read();
  Future<void> write(String value);
}

class PreferencesStore implements ProgressStore {
  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_saveKey);

  @override
  Future<void> write(String value) async =>
      (await SharedPreferences.getInstance()).setString(_saveKey, value);
}

class AppState extends ChangeNotifier {
  AppState({
    required this.dictionary,
    required this.art,
    required this.store,
    Progress? progress,
    this.random,
    this.auth = const GuestAuth(),
    this.cloud = const NoCloud(),
    AccountCache? accountCache,
    this.user,
    this.cloudWait = defaultCloudWait,
  }) : progress = progress ?? Progress(),
       accountCache = accountCache ?? MemoryAccountCache() {
    _guest = user == null ? this.progress : Progress();
  }

  final GameDictionary dictionary;
  final ArtLibrary art;
  final ProgressStore store;
  final AuthService auth;
  final ProgressCloud cloud;
  final AccountCache accountCache;
  final Duration cloudWait;

  /// Fixed in tests; null means a fresh random source for every game.
  final Random? random;

  /// The progress being played: the guest's, or the signed-in player's.
  Progress progress;

  /// The signed-in player, or null for a guest.
  AppUser? user;

  /// The guest's own progress. It is kept as it was while someone is signed
  /// in, so signing out brings it back.
  late Progress _guest;

  /// True once the cloud copy has been read this session; until then nothing
  /// is written over it.
  bool _cloudChecked = false;
  Future<void> _queue = Future.value();

  bool get signedIn => user != null;

  static Future<AppState> load(
    AssetBundle bundle,
    ProgressStore store, {
    AuthService auth = const GuestAuth(),
    ProgressCloud cloud = const NoCloud(),
    AccountCache accountCache = const PreferencesAccountCache(),
  }) async {
    final words = await bundle.loadString('assets/data/words.txt');
    final common = await bundle.loadString('assets/data/common.txt');
    final state = AppState(
      dictionary: await compute(_parse, (words, common)),
      art: await ArtLibrary.load(bundle),
      store: store,
      progress: await _restore(store),
      auth: auth,
      cloud: cloud,
      accountCache: accountCache,
    );
    AppUser? saved;
    try {
      saved = await auth.restore();
    } catch (error) {
      debugPrint('Could not restore the sign-in: $error');
    }
    if (saved != null) await state._enter(saved, background: true);
    return state;
  }

  static GameDictionary _parse((String, String) text) =>
      GameDictionary.parse(text.$1, text.$2);

  /// A damaged or unreadable save starts a new game instead of failing.
  static Future<Progress> _restore(ProgressStore store) async {
    try {
      final saved = await store.read();
      if (saved == null) return Progress();
      return Progress.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    } catch (error) {
      debugPrint('Could not restore progress: $error');
      return Progress();
    }
  }

  /// Call after changing [progress].
  Future<void> commit() async {
    notifyListeners();
    progress.savedAt = DateTime.now().millisecondsSinceEpoch;
    await _saveLocal();
    if (signedIn) unawaited(_cloudChecked ? _push() : _reconcile());
  }

  Future<void> reset() {
    progress = Progress(
      theme: progress.theme,
      sound: progress.sound,
      haptics: progress.haptics,
    );
    return commit();
  }

  // ---------------------------------------------------------------- account

  /// Throws [AuthFailure] when the server refuses.
  Future<void> signIn(String email, String password) async =>
      _enter(await auth.signIn(email.trim(), password));

  Future<void> signUp(String email, String password) async =>
      _enter(await auth.signUp(email.trim(), password));

  /// Back to the guest's own progress. Nothing is deleted: the account's
  /// copy stays in the cloud and on this device.
  Future<void> signOut() async {
    if (!signedIn) return;
    // Let the last save leave, but never hang while offline.
    await _queue.timeout(const Duration(seconds: 3), onTimeout: () {});
    try {
      await auth.signOut();
    } catch (error) {
      debugPrint('Could not sign out: $error');
    }
    _shareDeviceSettings(from: progress, to: _guest);
    user = null;
    progress = _guest;
    _cloudChecked = false;
    await _saveLocal();
    notifyListeners();
  }

  /// Switches to [who]'s progress. A new account starts from what the guest
  /// has earned; an old one gets its own back and the guest's save is left
  /// alone.
  Future<void> _enter(AppUser who, {bool background = false}) async {
    if (signedIn) await signOut();
    _guest = progress;
    user = who;
    _cloudChecked = false;
    progress = await _cached(who.uid) ?? _copyOf(_guest);
    _shareDeviceSettings(from: _guest, to: progress);
    notifyListeners();
    if (background) {
      unawaited(_reconcile());
    } else {
      await _reconcile();
    }
  }

  /// Compares the cloud copy with the one on the device; the newer wins.
  /// Never throws, and does nothing when the network is not there.
  Future<void> _reconcile() async {
    final who = user;
    if (who == null) return;
    try {
      final doc = await cloud.read(who.uid).timeout(cloudWait);
      if (user?.uid != who.uid) return;
      _cloudChecked = true;
      final remote = doc == null ? null : Progress.fromJson(doc);
      if (remote != null && remote.savedAt >= progress.savedAt) {
        _shareDeviceSettings(from: progress, to: remote);
        progress = remote;
        await _saveLocal();
        notifyListeners();
      } else {
        if (progress.savedAt == 0) {
          progress.savedAt = DateTime.now().millisecondsSinceEpoch;
        }
        await _saveLocal();
        await _push();
      }
    } catch (error) {
      debugPrint('Could not reach the cloud: $error');
    }
  }

  /// Writes go one after another so an old save never lands after a new one.
  Future<void> _push() {
    final who = user;
    if (who == null) return Future.value();
    final data = progress.toJson();
    _queue = _queue.then((_) async {
      try {
        await cloud.write(who.uid, data).timeout(cloudWait);
      } catch (error) {
        debugPrint('Could not save to the cloud: $error');
      }
    });
    return _queue;
  }

  Future<void> _saveLocal() async {
    try {
      final who = user;
      if (who == null) {
        await store.write(jsonEncode(progress.toJson()));
      } else {
        // The guest's save stays as it was, except the device settings.
        _shareDeviceSettings(from: progress, to: _guest);
        await store.write(jsonEncode(_guest.toJson()));
        await accountCache.write(who.uid, jsonEncode(progress.toJson()));
      }
    } catch (error) {
      debugPrint('Could not save progress: $error');
    }
  }

  Future<Progress?> _cached(String uid) async {
    try {
      final saved = await accountCache.read(uid);
      if (saved == null) return null;
      return Progress.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    } catch (error) {
      debugPrint('Could not read the saved copy: $error');
      return null;
    }
  }

  /// A copy that counts as older than anything saved in the cloud.
  static Progress _copyOf(Progress p) =>
      Progress.fromJson(p.toJson())..savedAt = 0;

  /// Sound, vibration and theme belong to the device, not to an account.
  static void _shareDeviceSettings({
    required Progress from,
    required Progress to,
  }) {
    to
      ..theme = from.theme
      ..sound = from.sound
      ..haptics = from.haptics;
  }

  // ---------------------------------------------------------- premium gear

  /// Premium gear is shown to signed-in players, and to anyone who already
  /// owns it.
  bool canSee(Item item) =>
      !item.premium || signedIn || progress.owned.contains(item.id);

  bool canBuy(Item item) =>
      (!item.premium || signedIn) && progress.canBuy(item);

  /// Whether a guest is missing premium gear in [slot] (to show the sign-in
  /// banner without saying what is there).
  bool hidesPremium(Slot slot) =>
      !signedIn &&
      items.any(
        (i) => i.premium && i.slot == slot && !progress.owned.contains(i.id),
      );

  // ----------------------------------------------------------------- theme

  /// An unknown saved value follows the system.
  ThemeMode get themeMode =>
      ThemeMode.values.asNameMap()[progress.theme] ?? ThemeMode.system;

  Future<void> setThemeMode(ThemeMode mode) {
    progress.theme = mode.name;
    return commit();
  }

  /// The art layers for the hero wearing [items].
  List<String> heroLayers(Iterable<Item> items) {
    final worn = {for (final item in items) item.slot: item.art};
    return [
      'hero',
      for (final slot in [
        Slot.armor,
        Slot.boots,
        Slot.charm,
        Slot.helmet,
        Slot.weapon,
      ])
        ?worn[slot],
    ];
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) => maybeOf(context)!;

  /// The state, or null outside the app (a widget tested on its own).
  static AppState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier;
}
