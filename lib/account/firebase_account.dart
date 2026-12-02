// Firebase Authentication (email and password) and Cloud Firestore (a NoSQL
// document database). Only main.dart builds these; everything else sees the
// AuthService and ProgressCloud interfaces, so tests need no Firebase.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_service.dart';
import 'progress_cloud.dart';

/// The Mongolian text for a Firebase Authentication error [code].
String authMessage(String code) => switch (code) {
  'invalid-email' => 'Имэйл хаяг буруу байна',
  'user-not-found' ||
  'wrong-password' ||
  'invalid-credential' => 'Имэйл эсвэл нууц үг буруу байна',
  'email-already-in-use' => 'Энэ имэйлээр аль хэдийн бүртгүүлсэн байна',
  'weak-password' => 'Нууц үг хэт сул байна ($minPasswordLength+ тэмдэгт)',
  'network-request-failed' => 'Интернэт холболтоо шалгана уу',
  'too-many-requests' => 'Хэт олон оролдлого. Түр хүлээгээд дахин оролдоно уу',
  'user-disabled' => 'Энэ хаяг хаагдсан байна',
  'operation-not-allowed' =>
    'Имэйлээр нэвтрэхийг хараахан идэвхжүүлээгүй байна',
  _ => 'Нэвтэрч чадсангүй ($code)',
};

class FirebaseAuthService implements AuthService {
  FirebaseAuthService([FirebaseAuth? auth])
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  bool get available => true;

  @override
  Future<AppUser?> restore() async {
    // The saved sign-in arrives with the first state event.
    final user = await _auth.authStateChanges().first.timeout(
      const Duration(seconds: 3),
      onTimeout: () => _auth.currentUser,
    );
    return user == null ? null : _appUser(user);
  }

  @override
  Future<AppUser> signIn(String email, String password) => _run(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<AppUser> signUp(String email, String password) => _run(
    () =>
        _auth.createUserWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> signOut() => _auth.signOut();

  Future<AppUser> _run(Future<UserCredential> Function() call) async {
    try {
      final credential = await call().timeout(const Duration(seconds: 20));
      final user = credential.user;
      if (user == null) throw const AuthFailure('Нэвтэрч чадсангүй');
      return _appUser(user);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(authMessage(error.code));
    } on TimeoutException {
      throw const AuthFailure('Сүлжээ удаан байна, дахин оролдоно уу');
    }
  }

  static AppUser _appUser(User user) =>
      AppUser(uid: user.uid, email: user.email ?? '');
}

/// One document per player: `users/{uid}` holds the email, the progress and
/// the time of the last save. The security rules let a player reach only
/// their own document.
class FirestoreProgressCloud implements ProgressCloud {
  FirestoreProgressCloud([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Future<Map<String, dynamic>?> read(String uid) async {
    final progress = (await _doc(uid).get()).data()?['progress'];
    return progress is Map ? Map<String, dynamic>.from(progress) : null;
  }

  @override
  Future<void> write(String uid, String email, Map<String, dynamic> progress) =>
      _doc(uid).set({
        'email': email,
        'progress': progress,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
