// Figma screen «01 Нүүр».
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_state.dart';
import '../home_art.dart';
import '../theme.dart';
import '../theme_button.dart';
import 'auth_screen.dart';
import 'guide_screen.dart';
import 'map_screen.dart';
import 'rules_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  /// The first «Тоглох» explains how to play; later ones go to the map.
  void _play(BuildContext context) {
    final state = AppScope.of(context);
    if (state.progress.guideSeen) {
      _open(context, const MapScreen());
    } else {
      state.markGuideSeen();
      _open(context, const GuideScreen());
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // The sky is dark in both themes.
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const HomeBackdrop(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: LayoutBuilder(builder: _content),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _content(BuildContext context, BoxConstraints box) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          GlassIconButton(
            key: const Key('settings'),
            icon: Icons.settings,
            label: 'Тохиргоо',
            onPressed: () => _open(context, const SettingsScreen()),
          ),
          const SizedBox(width: 8),
          GlassIconButton(
            key: const Key('account-home'),
            icon: AppScope.of(context).signedIn
                ? Icons.account_circle
                : Icons.person,
            label: 'Бүртгэл',
            onPressed: () => _open(context, const AuthScreen()),
          ),
          const Spacer(),
          const ThemeButton(onArt: true),
        ],
      ),
      const SizedBox(height: 8),
      // Shrinks the title on short phones and with large text.
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: box.maxHeight * 0.31),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [GameLogo(), SizedBox(height: 6), _Motto()],
          ),
        ),
      ),
      const Expanded(child: HomeStage()),
      const SizedBox(height: 8),
      PlayButton(key: const Key('play'), onPressed: () => _play(context)),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: GlassButton(
              'Дэлгүүр',
              key: const Key('home-shop'),
              onPressed: () => _open(context, const ShopScreen()),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GlassButton(
              'Дүрэм',
              key: const Key('rules'),
              onPressed: () => _open(context, const RulesScreen()),
            ),
          ),
        ],
      ),
    ],
  );
}

class _Motto extends StatelessWidget {
  const _Motto();

  @override
  Widget build(BuildContext context) => Text(
    'Үг бол чиний хамгийн хүчтэй зэвсэг',
    style: textStyle(
      15,
      weight: FontWeight.w500,
      color: const Color(0xFFFFF1D0),
    ).copyWith(shadows: const [Shadow(color: Colors.black, blurRadius: 6)]),
  );
}
