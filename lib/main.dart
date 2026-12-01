import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'app_state.dart';
import 'ui/theme.dart';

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

  Future<AppState> _load() => AppState.load(rootBundle, PreferencesStore());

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
                  'ҮГИЙН БААТАР',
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
