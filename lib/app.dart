import 'package:flutter/material.dart';

import 'app_state.dart';
import 'ui/screens/home_screen.dart';
import 'ui/svg_art.dart';
import 'ui/theme.dart';

class WordGameApp extends StatelessWidget {
  const WordGameApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: ArtScope(
      library: state.art,
      // Rebuilds when the player changes the theme.
      child: ListenableBuilder(
        listenable: state,
        builder: (context, home) => MaterialApp(
          title: 'Үгийн Баатар',
          debugShowCheckedModeBanner: false,
          theme: appTheme(Brightness.light),
          darkTheme: appTheme(Brightness.dark),
          themeMode: state.themeMode,
          // Very large system text would push the board off the screen.
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: child!,
          ),
          home: home,
        ),
        child: const HomeScreen(),
      ),
    ),
  );
}
