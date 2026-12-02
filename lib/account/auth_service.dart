// Who is playing. The app works without an account; signing in unlocks the
// premium gear and keeps progress in the cloud.

class AppUser {
  const AppUser({required this.uid, required this.email});

  final String uid;
  final String email;
}

/// A sign-in problem whose [message] can be shown to the player as it is.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthService {
  /// False when no sign-in service is connected (tests, builds without
  /// Firebase). The account screen then says so instead of failing.
  bool get available;

  /// The player who was signed in last time, or null.
  Future<AppUser?> restore();

  Future<AppUser> signIn(String email, String password);

  Future<AppUser> signUp(String email, String password);

  Future<void> signOut();
}

/// Used when there is no sign-in service: everyone is a guest.
class GuestAuth implements AuthService {
  const GuestAuth();

  @override
  bool get available => false;

  @override
  Future<AppUser?> restore() async => null;

  @override
  Future<AppUser> signIn(String email, String password) =>
      Future.error(const AuthFailure('Нэвтрэх үйлчилгээ холбогдоогүй байна'));

  @override
  Future<AppUser> signUp(String email, String password) =>
      signIn(email, password);

  @override
  Future<void> signOut() async {}
}

const minPasswordLength = 6;

/// Checks what can be checked before asking the server; null means fine.
String? checkCredentials(String email, String password) {
  final address = email.trim();
  if (address.isEmpty || !address.contains('@') || !address.contains('.')) {
    return 'Имэйл хаягаа зөв бичнэ үү';
  }
  if (password.length < minPasswordLength) {
    return 'Нууц үг хамгийн багадаа $minPasswordLength тэмдэгт байна';
  }
  return null;
}
