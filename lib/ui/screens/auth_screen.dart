// Sign in, create an account, or sign out. Playing without an account stays
// possible; an account unlocks the premium gear and keeps progress online.
import 'package:flutter/material.dart';

import '../../account/auth_service.dart';
import '../../app_state.dart';
import '../theme.dart';
import '../widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(AppState state) async {
    final problem = checkCredentials(_email.text, _password.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_creating) {
        await state.signUp(_email.text, _password.text);
      } else {
        await state.signIn(_email.text, _password.text);
      }
      if (mounted) await Navigator.of(context).maybePop();
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } catch (error) {
      debugPrint('Sign-in failed: $error');
      if (mounted) setState(() => _error = 'Нэвтэрч чадсангүй');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  // Reads the painted screens' colours, like the rest of the screen.
  Widget build(BuildContext context) =>
      PaintedTheme(child: Builder(builder: _build));

  Widget _build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    return GameScreen(
      header: ScreenHeader(
        title: user != null
            ? 'Бүртгэл'
            : _creating
            ? 'Бүртгүүлэх'
            : 'Нэвтрэх',
      ),
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              if (user != null)
                _account(state, user)
              else if (!state.auth.available)
                _note('Нэвтрэх үйлчилгээ холбогдоогүй байна.')
              else
                _form(state),
            ],
          ),
        ),
      ],
    );
  }

  Widget _note(String text) => Panel(
    child: Text(
      text,
      key: const Key('auth-note'),
      style: textStyle(15, color: context.colors.textMuted),
    ),
  );

  Widget _account(AppState state, AppUser user) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Нэвтэрсэн',
              style: textStyle(13, color: context.colors.textMuted),
            ),
            const SizedBox(height: 2),
            Text(
              user.email,
              key: const Key('auth-email-shown'),
              style: textStyle(18, weight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Text(
              'Ахиц нь таны бүртгэлд хадгалагдаж, илүү хүчтэй хэрэглэл '
              'дэлгүүрт харагдана.',
              style: textStyle(14, color: context.colors.textMuted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      GameButton(
        'Гарах',
        key: const Key('sign-out'),
        kind: ButtonKind.secondary,
        onPressed: () async {
          await state.signOut();
          if (mounted) await Navigator.of(context).maybePop();
        },
      ),
    ],
  );

  Widget _form(AppState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _creating
                  ? 'Бүртгэл үүсгэвэл одоогийн ахиц чинь бүртгэлд орно.'
                  : 'Нэвтэрвэл хадгалсан ахиц чинь ачаалагдана.',
              style: textStyle(14, color: context.colors.textMuted),
            ),
            const SizedBox(height: 12),
            _field(
              const Key('auth-email'),
              _email,
              'Имэйл',
              keyboard: TextInputType.emailAddress,
              autofill: const [AutofillHints.email],
            ),
            const SizedBox(height: 10),
            _field(
              const Key('auth-password'),
              _password,
              'Нууц үг',
              obscure: true,
              autofill: const [AutofillHints.password],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                key: const Key('auth-error'),
                style: textStyle(
                  14,
                  weight: FontWeight.w700,
                  color: context.colors.danger,
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      GameButton(
        _busy
            ? 'Түр хүлээнэ үү…'
            : _creating
            ? 'Бүртгүүлэх'
            : 'Нэвтрэх',
        key: const Key('auth-submit'),
        onPressed: _busy ? null : () => _submit(state),
      ),
      const SizedBox(height: 10),
      GameButton(
        _creating ? 'Бүртгэлтэй юу? Нэвтрэх' : 'Шинээр бүртгүүлэх',
        key: const Key('auth-toggle'),
        kind: ButtonKind.secondary,
        onPressed: _busy
            ? null
            : () => setState(() {
                _creating = !_creating;
                _error = null;
              }),
      ),
    ],
  );

  Widget _field(
    Key key,
    TextEditingController controller,
    String label, {
    bool obscure = false,
    TextInputType? keyboard,
    Iterable<String>? autofill,
  }) => TextField(
    key: key,
    controller: controller,
    obscureText: obscure,
    keyboardType: keyboard,
    autofillHints: autofill,
    autocorrect: false,
    enableSuggestions: !obscure,
    style: textStyle(16, color: context.colors.text),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: textStyle(15, color: context.colors.textMuted),
      filled: true,
      fillColor: context.colors.panelAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: context.colors.panelBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: context.colors.panelBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.gold, width: 2),
      ),
    ),
  );
}
