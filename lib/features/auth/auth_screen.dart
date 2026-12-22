import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/legal/legal_documents.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../legal/legal_screen.dart';

/// Sade yerel giriş ve kayıt ekranı (`AuthRepository` soyutlaması üzerinde).
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  bool _busy = false;
  String? _error;

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = context.app;
    final res = _isRegister
        ? await app.registerWithEmail(
            email: _email.text,
            password: _password.text,
            displayName: _name.text,
          )
        : await app.signInWithEmail(
            email: _email.text,
            password: _password.text,
          );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res.success ? null : context.t(res.errorKey ?? 'auth.errGeneric');
    });
  }

  Future<void> _googleSignIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await context.app.signInWithGoogle();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res.success ? null : context.t(res.errorKey ?? 'auth.errGeneric');
    });
  }

  void _openLegal(LegalDocType type) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LegalScreen(type: type)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: [
          TextButton(
            onPressed: () =>
                app.setLang(app.lang == AppLang.tr ? AppLang.en : AppLang.tr),
            child: Text(
              app.lang == AppLang.tr ? 'EN' : 'TR',
              style: kMono.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            tooltip: context.t('settings.dark'),
            icon: Icon(
              app.themeMode == ThemeMode.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              size: 20,
            ),
            onPressed: () => app.setDark(app.themeMode != ThemeMode.dark),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              context.t('auth.heading'),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.t('auth.subheading'),
              style: TextStyle(color: cs.secondary),
            ),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: false, label: Text(context.t('auth.signIn'))),
                ButtonSegment(value: true, label: Text(context.t('auth.register'))),
              ],
              selected: {_isRegister},
              onSelectionChanged: (s) => setState(() {
                _isRegister = s.first;
                _error = null;
              }),
            ),
            const SizedBox(height: 14),
            if (_error != null) NoticeStrip(text: _error!, error: true),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isRegister) ...[
                    TextField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      decoration:
                          InputDecoration(labelText: context.t('auth.name')),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: context.t('auth.email'),
                      hintText: 'dev@example.com',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    onSubmitted: (_) => _busy ? null : _submitEmail(),
                    decoration: InputDecoration(
                      labelText: context.t('auth.password'),
                      helperText: context.t('auth.passwordHint'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _submitEmail,
                      child: Text(context.t(
                          _isRegister ? 'auth.register' : 'auth.signIn')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _busy ? null : _googleSignIn,
              icon: const Icon(Icons.login, size: 18),
              label: Text(context.t('auth.google')),
            ),
            const SizedBox(height: 6),
            Text(
              context.t('auth.googleMockNote'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: cs.secondary),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              children: [
                TextButton(
                  onPressed: () => _openLegal(LegalDocType.privacyPolicy),
                  child: Text(context.t('legal.privacy')),
                ),
                TextButton(
                  onPressed: () => _openLegal(LegalDocType.termsOfUse),
                  child: Text(context.t('legal.terms')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
