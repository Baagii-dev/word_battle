// Switches between the light and the dark appearance.
import 'package:flutter/material.dart';

import '../app_state.dart';
import 'theme.dart';

extension on ThemeMode {
  (IconData, String) get look => this == ThemeMode.dark
      ? (Icons.dark_mode, 'Харанхуй')
      : (Icons.light_mode, 'Гэрэл');

  ThemeMode get next =>
      this == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
}

class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // Until the player chooses, the app follows the phone; show what that is.
    final shown = switch (state.themeMode) {
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
      final chosen => chosen,
    };
    final (icon, label) = shown.look;
    final colors = context.colors;
    return Semantics(
      button: true,
      label: 'Өнгөний горим: $label',
      excludeSemantics: true,
      child: Material(
        color: colors.deep,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          key: const Key('theme'),
          borderRadius: BorderRadius.circular(22),
          onTap: () => state.setThemeMode(shown.next),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: colors.deepAccent),
                const SizedBox(width: 6),
                Text(
                  label,
                  key: const Key('theme-label'),
                  style: textStyle(
                    13,
                    weight: FontWeight.w700,
                    color: colors.onDeep,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
