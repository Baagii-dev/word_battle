// Figma screen «01 Нүүр».
import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../theme.dart';
import '../theme_button.dart';
import '../widgets.dart';
import 'auth_screen.dart';
import 'map_screen.dart';
import 'rules_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) => GameScreen(
    children: [
      Row(
        children: [
          Semantics(
            button: true,
            label: 'Тохиргоо',
            child: InkResponse(
              key: const Key('settings'),
              onTap: () => _open(context, const SettingsScreen()),
              child: CircleAvatar(
                radius: 20,
                backgroundColor: context.colors.deep,
                child: Icon(Icons.settings, color: context.colors.deepAccent),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Бүртгэл',
            child: InkResponse(
              key: const Key('account-home'),
              onTap: () => _open(context, const AuthScreen()),
              child: CircleAvatar(
                radius: 20,
                backgroundColor: context.colors.deep,
                child: Icon(
                  AppScope.of(context).signedIn
                      ? Icons.account_circle
                      : Icons.person_outline,
                  color: context.colors.deepAccent,
                ),
              ),
            ),
          ),
          const Spacer(),
          const ThemeButton(),
        ],
      ),
      Expanded(
        child: Center(
          // Shrinks the title art instead of scrolling on short phones.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ҮГИЙН',
                  style: textStyle(
                    64,
                    weight: FontWeight.w900,
                    color: context.colors.title,
                    height: 1,
                  ),
                ),
                Text(
                  'ДОМОГ',
                  style: textStyle(
                    58,
                    weight: FontWeight.w900,
                    color: context.colors.title,
                    height: 1,
                  ),
                ),
                Text(
                  'Үг бол чиний хамгийн хүчтэй зэвсэг',
                  style: textStyle(
                    15,
                    weight: FontWeight.w500,
                    color: context.colors.onBackgroundMuted,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: 280,
                  height: 280,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.colors.backdrop,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.gold, width: 4),
                  ),
                  child: const HeroView(size: 230),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, letter) in 'ДОМОГ'.split('').indexed)
                      Padding(
                        padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                        child: LetterTile(letter, size: 48),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      GameButton(
        'Тоглох',
        key: const Key('play'),
        height: 56,
        onPressed: () => _open(context, const MapScreen()),
      ),
      const SizedBox(height: 10),
      GameButton(
        'Хэрэглэл ба дэлгүүр',
        key: const Key('home-shop'),
        kind: ButtonKind.gold,
        onPressed: () => _open(context, const ShopScreen()),
      ),
      const SizedBox(height: 10),
      GameButton(
        'Дүрэм',
        key: const Key('rules'),
        kind: ButtonKind.secondary,
        onPressed: () => _open(context, const RulesScreen()),
      ),
    ],
  );
}
