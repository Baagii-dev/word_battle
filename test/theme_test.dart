// Text must stay readable in both themes (WCAG contrast ratio).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/ui/theme.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  for (final (name, c) in [
    ('light', GameColors.light),
    ('dark', GameColors.dark),
    ('night', GameColors.night),
    ('day', GameColors.day),
  ]) {
    test('$name theme text is readable', () {
      final pairs = <String, (Color, Color)>{
        'title': (c.onBackground, c.background),
        'subtitle': (c.onBackgroundMuted, c.background),
        'accent title': (c.title, c.background),
        'defeat title': (c.danger, c.background),
        'message': (c.onDeep, c.deep),
        'gold': (c.deepAccent, c.deep),
        for (final (surface, color) in [
          ('panel', c.panel),
          ('locked card', c.panelAlt),
        ]) ...{
          'text on $surface': (c.text, color),
          'muted on $surface': (c.textMuted, color),
        },
        'danger on panel': (c.danger, c.panel),
        'info on panel': (c.info, c.panel),
        'success on panel': (c.success, c.panel),
      };
      for (final entry in pairs.entries) {
        final (foreground, background) = entry.value;
        expect(
          contrast(foreground, background),
          greaterThanOrEqualTo(4.5),
          reason: entry.key,
        );
      }
    });
  }

  test('fixed colours are readable', () {
    // Tiles carry large bold letters (3:1); button labels are bold 16.
    for (final face in [
      AppColors.tile,
      AppColors.rare,
      AppColors.goldLight,
      AppColors.gold,
    ]) {
      expect(contrast(AppColors.ink, face), greaterThanOrEqualTo(4.5));
    }
    for (final badge in [
      AppColors.red,
      AppColors.blue,
      AppColors.shield,
      AppColors.ink,
    ]) {
      expect(contrast(AppColors.white, badge), greaterThanOrEqualTo(4.0));
    }
  });

  test('themes blend without gaps', () {
    final half = GameColors.light.lerp(GameColors.dark, 0.5);
    expect(half.named.keys, GameColors.light.named.keys);
    expect(
      GameColors.light.lerp(GameColors.dark, 1).named,
      GameColors.dark.named,
    );
    expect(GameColors.light.lerp(null, 0.5), same(GameColors.light));
  });
}
