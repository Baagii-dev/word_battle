// Where a signed-in player's progress lives online, and a local copy of it.
import 'package:shared_preferences/shared_preferences.dart';

abstract class ProgressCloud {
  /// The saved progress of [uid], or null if there is none yet.
  Future<Map<String, dynamic>?> read(String uid);

  Future<void> write(String uid, String email, Map<String, dynamic> progress);
}

/// Used when there is no database: nothing is stored online.
class NoCloud implements ProgressCloud {
  const NoCloud();

  @override
  Future<Map<String, dynamic>?> read(String uid) async => null;

  @override
  Future<void> write(
    String uid,
    String email,
    Map<String, dynamic> progress,
  ) async {}
}

/// The progress of each account on this device, so play works offline and a
/// guest's own save is never touched by someone else's account.
abstract class AccountCache {
  Future<String?> read(String uid);

  Future<void> write(String uid, String value);
}

class MemoryAccountCache implements AccountCache {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String uid) async => values[uid];

  @override
  Future<void> write(String uid, String value) async => values[uid] = value;
}

class PreferencesAccountCache implements AccountCache {
  const PreferencesAccountCache();

  static String _key(String uid) => 'progress_$uid';

  @override
  Future<String?> read(String uid) async =>
      (await SharedPreferences.getInstance()).getString(_key(uid));

  @override
  Future<void> write(String uid, String value) async =>
      (await SharedPreferences.getInstance()).setString(_key(uid), value);
}
