// Switches between the system, light and dark appearance.
import 'package:flutter/material.dart';

import '../app_state.dart';
import 'theme.dart';

extension on ThemeMode {
  (IconData, String) get look => switch (this) {
    ThemeMode.system => (Icons.brightness_auto, 'Систем'),
    ThemeMode.light => (Icons.light_mode, 'Гэрэл'),
    ThemeMode.dark => (Icons.dark_mode, 'Харанхуй'),
  };

  ThemeMode get next => ThemeMode.values[(index + 1) % ThemeMode.values.length];
}

class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final (icon, label) = state.themeMode.look;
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
          onTap: () => state.setThemeMode(state.themeMode.next),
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
