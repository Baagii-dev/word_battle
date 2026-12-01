// Design tokens. The Figma plugin is generated from these classes by
// tool/make_figma_plugin.py, so names and values stay the same in both.
import 'package:flutter/material.dart';

/// Colours that look the same in the light and the dark theme: tiles, buttons
/// and badges keep their identity.
abstract final class AppColors {
  static const parchment = Color(0xFFF4E4C1);
  static const parchmentDark = Color(0xFFE3CB94);
  static const ink = Color(0xFF3B2A1A);
  static const inkSoft = Color(0xFF7A6248);
  static const red = Color(0xFFB8402A);
  static const gold = Color(0xFFE9B44C);
  static const goldLight = Color(0xFFFFD66B);
  static const blue = Color(0xFF2E7DB5);
  static const green = Color(0xFF4C9A52);
  static const shield = Color(0xFF45759B);
  static const tile = Color(0xFFF7D58A);
  static const tileEdge = Color(0xFFB9823B);
  static const rare = Color(0xFFF6A45C);
  static const disabled = Color(0xFF9A8F7E);
  static const cursed = Color(0xFF4A3557);
  static const white = Color(0xFFFFFFFF);
}

/// Colours that change with the theme. Read them with `context.colors`.
@immutable
class GameColors extends ThemeExtension<GameColors> {
  const GameColors({
    required this.background,
    required this.onBackground,
    required this.onBackgroundMuted,
    required this.title,
    required this.deep,
    required this.onDeep,
    required this.deepAccent,
    required this.panel,
    required this.panelAlt,
    required this.panelBorder,
    required this.text,
    required this.textMuted,
    required this.danger,
    required this.info,
    required this.success,
    required this.buttonEdge,
    required this.backdrop,
  });

  static const light = GameColors(
    background: Color(0xFFF7EFDD),
    onBackground: Color(0xFF1F2A44),
    onBackgroundMuted: Color(0xFF6A5233),
    title: Color(0xFFA8351F),
    deep: Color(0xFFEADBB5),
    onDeep: Color(0xFF3B2A1A),
    deepAccent: Color(0xFF7A4200),
    panel: Color(0xFFFFFFFF),
    panelAlt: Color(0xFFEFE4C8),
    panelBorder: Color(0xFFB9823B),
    text: Color(0xFF3B2A1A),
    textMuted: Color(0xFF6E5640),
    danger: Color(0xFFA8351F),
    info: Color(0xFF1F618F),
    success: Color(0xFF2F6E37),
    buttonEdge: Color(0xFF3B2A1A),
    backdrop: Color(0xFFF4E4C1),
  );

  static const dark = GameColors(
    background: Color(0xFF141C30),
    onBackground: Color(0xFFF4E4C1),
    onBackgroundMuted: Color(0xFFCDBB90),
    title: Color(0xFFFFD66B),
    deep: Color(0xFF0A0F1D),
    onDeep: Color(0xFFF4E4C1),
    deepAccent: Color(0xFFFFD66B),
    panel: Color(0xFF253150),
    panelAlt: Color(0xFF1C2540),
    panelBorder: Color(0xFF8A6A3A),
    text: Color(0xFFF4E4C1),
    textMuted: Color(0xFFC4B393),
    danger: Color(0xFFFF9C82),
    info: Color(0xFF8CC8F5),
    success: Color(0xFF8FDB97),
    buttonEdge: Color(0xFF05080F),
    backdrop: Color(0xFF55648C),
  );

  final Color background, onBackground, onBackgroundMuted, title;
  final Color deep, onDeep, deepAccent;
  final Color panel, panelAlt, panelBorder, text, textMuted;
  final Color danger, info, success;
  final Color buttonEdge, backdrop;

  /// Used by the design export and the contrast tests.
  Map<String, Color> get named => {
    'background': background,
    'onBackground': onBackground,
    'onBackgroundMuted': onBackgroundMuted,
    'title': title,
    'deep': deep,
    'onDeep': onDeep,
    'deepAccent': deepAccent,
    'panel': panel,
    'panelAlt': panelAlt,
    'panelBorder': panelBorder,
    'text': text,
    'textMuted': textMuted,
    'danger': danger,
    'info': info,
    'success': success,
    'buttonEdge': buttonEdge,
    'backdrop': backdrop,
  };

  @override
  GameColors copyWith() => this;

  @override
  GameColors lerp(GameColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return GameColors(
      background: mix(background, other.background),
      onBackground: mix(onBackground, other.onBackground),
      onBackgroundMuted: mix(onBackgroundMuted, other.onBackgroundMuted),
      title: mix(title, other.title),
      deep: mix(deep, other.deep),
      onDeep: mix(onDeep, other.onDeep),
      deepAccent: mix(deepAccent, other.deepAccent),
      panel: mix(panel, other.panel),
      panelAlt: mix(panelAlt, other.panelAlt),
      panelBorder: mix(panelBorder, other.panelBorder),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      danger: mix(danger, other.danger),
      info: mix(info, other.info),
      success: mix(success, other.success),
      buttonEdge: mix(buttonEdge, other.buttonEdge),
      backdrop: mix(backdrop, other.backdrop),
    );
  }
}

extension GameColorsContext on BuildContext {
  GameColors get colors => Theme.of(this).extension<GameColors>()!;
}

/// Without a [color] the text takes the theme's text colour.
TextStyle textStyle(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? height,
}) => TextStyle(
  fontFamily: 'Roboto',
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
);

ThemeData appTheme(Brightness brightness) {
  final colors = brightness == Brightness.dark
      ? GameColors.dark
      : GameColors.light;
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: colors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.red,
      brightness: brightness,
      surface: colors.panel,
      onSurface: colors.text,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: colors.text,
      displayColor: colors.text,
    ),
    dialogTheme: DialogThemeData(backgroundColor: colors.panel),
    extensions: [colors],
  );
}
