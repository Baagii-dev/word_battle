// Loaded content and the saved progress, shared by all screens.
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/dictionary.dart';
import 'game/models.dart';
import 'game/progress.dart';
import 'ui/svg_art.dart';

const _saveKey = 'progress';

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
  }) : progress = progress ?? Progress();

  final GameDictionary dictionary;
  final ArtLibrary art;
  final ProgressStore store;

  /// Fixed in tests; null means a fresh random source for every game.
  final Random? random;
  Progress progress;

  static Future<AppState> load(AssetBundle bundle, ProgressStore store) async {
    final words = await bundle.loadString('assets/data/words.txt');
    final common = await bundle.loadString('assets/data/common.txt');
    return AppState(
      dictionary: await compute(_parse, (words, common)),
      art: await ArtLibrary.load(bundle),
      store: store,
      progress: await _restore(store),
    );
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
    try {
      await store.write(jsonEncode(progress.toJson()));
    } catch (error) {
      debugPrint('Could not save progress: $error');
    }
  }

  Future<void> reset() {
    progress = Progress(
      theme: progress.theme,
      sound: progress.sound,
      haptics: progress.haptics,
    );
    return commit();
  }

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

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
