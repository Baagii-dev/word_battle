// In-memory stand-ins for Firebase, so tests need no network or plugins.
import 'dart:async';

import 'package:word_game/account/auth_service.dart';
import 'package:word_game/account/progress_cloud.dart';

class FakeAuth implements AuthService {
  FakeAuth({this.available = true, this.current});

  @override
  final bool available;

  /// Who is signed in now (also what [restore] returns).
  AppUser? current;

  /// email → password
  final Map<String, String> passwords = {};
  final Map<String, String> uids = {};

  /// Creates an account without signing in.
  AppUser register(String email, String password) {
    passwords[email] = password;
    final uid = uids.putIfAbsent(email, () => 'uid-${uids.length + 1}');
    return AppUser(uid: uid, email: email);
  }

  @override
  Future<AppUser?> restore() async => current;

  @override
  Future<AppUser> signIn(String email, String password) async {
    if (passwords[email] != password) {
      throw const AuthFailure('Имэйл эсвэл нууц үг буруу байна');
    }
    return current = AppUser(uid: uids[email]!, email: email);
  }

  @override
  Future<AppUser> signUp(String email, String password) async {
    if (passwords.containsKey(email)) {
      throw const AuthFailure('Энэ имэйлээр аль хэдийн бүртгүүлсэн байна');
    }
    return current = register(email, password);
  }

  @override
  Future<void> signOut() async => current = null;
}

class FakeCloud implements ProgressCloud {
  /// uid → the progress document
  final Map<String, Map<String, dynamic>> docs = {};
  final List<String> writes = [];

  /// Reads and writes fail, as when there is no connection.
  bool offline = false;

  /// Reads and writes never finish, as Firestore does while offline.
  bool hang = false;

  @override
  Future<Map<String, dynamic>?> read(String uid) async {
    if (hang) return Completer<Map<String, dynamic>?>().future;
    if (offline) throw StateError('offline');
    final doc = docs[uid];
    return doc == null ? null : Map<String, dynamic>.from(doc);
  }

  @override
  Future<void> write(
    String uid,
    String email,
    Map<String, dynamic> progress,
  ) async {
    if (hang) return Completer<void>().future;
    if (offline) throw StateError('offline');
    docs[uid] = Map<String, dynamic>.from(progress);
    writes.add(uid);
  }
}
