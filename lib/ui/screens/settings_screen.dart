// Figma screen «Тохиргоо».
import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../theme.dart';
import '../theme_button.dart';
import '../widgets.dart';
import 'auth_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmReset(BuildContext context, AppState state) async {
    final reset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ахицыг устгах уу?'),
        content: const Text(
          'Давсан үлгэр, зоос, туршлага, хэрэглэл бүгд устана.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Болих', style: textStyle(15, weight: FontWeight.w700)),
          ),
          SizedBox(
            width: 110,
            child: GameButton(
              'Устгах',
              key: const Key('reset-confirm'),
              height: 44,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ),
        ],
      ),
    );
    if (reset == true) await state.reset();
  }

  @override
  // Reads the painted screens' colours, like the rest of the screen.
  Widget build(BuildContext context) =>
      PaintedTheme(child: Builder(builder: _build));

  Widget _build(BuildContext context) {
    final state = AppScope.of(context);
    final progress = state.progress;
    Widget toggle(Key key, String label, bool value, void Function(bool) set) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: textStyle(17, weight: FontWeight.w700),
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: GameButton(
                    value ? 'Асаалттай' : 'Унтраалттай',
                    key: key,
                    kind: value ? ButtonKind.gold : ButtonKind.secondary,
                    height: 44,
                    fontSize: 14,
                    onPressed: () {
                      set(!value);
                      state.commit();
                    },
                  ),
                ),
              ],
            ),
          ),
        );

    return GameScreen(
      header: const ScreenHeader(title: 'Тохиргоо'),
      children: [
        toggle(
          const Key('sound'),
          'Дуу',
          progress.sound,
          (v) => progress.sound = v,
        ),
        toggle(
          const Key('haptics'),
          'Чичиргээ',
          progress.haptics,
          (v) => progress.haptics = v,
        ),
        const Panel(
          child: Row(
            children: [
              Expanded(child: _ThemeLabel()),
              ThemeButton(),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Panel(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Бүртгэл',
                      style: textStyle(17, weight: FontWeight.w700),
                    ),
                    Text(
                      state.user?.email ?? 'Нэвтрээгүй (зочин)',
                      key: const Key('account-status'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(13, color: context.colors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 120,
                child: GameButton(
                  state.signedIn ? 'Бүртгэл' : 'Нэвтрэх',
                  key: const Key('account'),
                  kind: state.signedIn ? ButtonKind.secondary : ButtonKind.gold,
                  height: 44,
                  fontSize: 14,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        GameButton(
          'Ахицыг устгах',
          key: const Key('reset'),
          kind: ButtonKind.secondary,
          onPressed: () => _confirmReset(context, state),
        ),
      ],
    );
  }
}

class _ThemeLabel extends StatelessWidget {
  const _ThemeLabel();

  @override
  Widget build(BuildContext context) =>
      Text('Өнгөний горим', style: textStyle(17, weight: FontWeight.w700));
}
