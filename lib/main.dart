import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'account/auth_service.dart';
import 'account/firebase_account.dart';
import 'account/progress_cloud.dart';
import 'app.dart';
import 'app_state.dart';
import 'firebase_options.dart';
import 'ui/theme.dart';

/// Run with `--dart-define=FIREBASE_EMULATOR=localhost` to talk to the local
/// Firebase emulators (`firebase emulators:start`) instead of the real project.
const _emulatorHost = String.fromEnvironment('FIREBASE_EMULATOR');

(AuthService, ProgressCloud)? _connected;

/// Connects Firebase. The game plays without it, so a failure only means that
/// everyone is a guest.
Future<(AuthService, ProgressCloud)> _connect() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (_emulatorHost.isNotEmpty) {
      await FirebaseAuth.instance.useAuthEmulator(_emulatorHost, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(_emulatorHost, 8080);
    }
    return (FirebaseAuthService(), FirestoreProgressCloud());
  } catch (error) {
    debugPrint('Firebase is not available: $error');
    return (const GuestAuth(), const NoCloud());
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const _Boot());
}

/// Shows a splash while the dictionary loads.
class _Boot extends StatefulWidget {
  const _Boot();

  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  late Future<AppState> _state = _load();

  Future<AppState> _load() async {
    final (auth, cloud) = _connected ??= await _connect();
    return AppState.load(
      rootBundle,
      PreferencesStore(),
      auth: auth,
      cloud: cloud,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AppState>(
    future: _state,
    builder: (context, snapshot) {
      final state = snapshot.data;
      if (state != null) return WordGameApp(state: state);
      final failed = snapshot.hasError;
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ҮГИЙН ДОМОГ',
                  style: textStyle(
                    32,
                    weight: FontWeight.w900,
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(height: 20),
                if (!failed)
                  const CircularProgressIndicator(color: AppColors.gold)
                else ...[
                  Text('Тоглоомыг ачаалж чадсангүй', style: textStyle(15)),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => setState(() => _state = _load()),
                    child: const Text('Дахин оролдох'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
