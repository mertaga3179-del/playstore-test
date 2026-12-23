import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/legal/legal_documents.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../legal/legal_screen.dart';

/// Koyu temalı, sade ve ürün kalitesinde giriş / kayıt ekranı.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  bool _busy = false;
  bool _obscurePassword = true;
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
    final c = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(0.0, double.infinity),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                c.accentBlue,
                                c.surfaceElevated,
                              ],
                            ),
                            border: Border.all(
                              color: c.accentBlue.withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Icon(
                            Icons.verified_user_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AppConfig.appName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.t('auth.subheading'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: c.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      AppCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: c.scaffold,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: c.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  _AuthTabPill(
                                    label: context.t('auth.signIn'),
                                    selected: !_isRegister,
                                    onTap: () => setState(() {
                                      _isRegister = false;
                                      _error = null;
                                    }),
                                  ),
                                  _AuthTabPill(
                                    label: context.t('auth.register'),
                                    selected: _isRegister,
                                    onTap: () => setState(() {
                                      _isRegister = true;
                                      _error = null;
                                    }),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (_error != null) NoticeStrip(text: _error!, error: true),
                            if (_isRegister) ...[
                              TextField(
                                controller: _name,
                                textInputAction: TextInputAction.next,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  prefixIcon:
                                      const Icon(Icons.person_outline_rounded),
                                  labelText: context.t('auth.name'),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              enableSuggestions: false,
                              autofillHints: const [AutofillHints.email],
                              decoration: InputDecoration(
                                prefixIcon:
                                    const Icon(Icons.mail_outline_rounded),
                                labelText: context.t('auth.email'),
                                hintText: context.t('auth.emailHint'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _password,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autocorrect: false,
                              enableSuggestions: false,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) => _busy ? null : _submitEmail(),
                              decoration: InputDecoration(
                                prefixIcon:
                                    const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                  ),
                                ),
                                labelText: context.t('auth.password'),
                                helperText: context.t('auth.passwordHint'),
                              ),
                            ),
                            const SizedBox(height: 18),
                            PrimaryActionButton(
                              label: context.t(
                                  _isRegister ? 'auth.register' : 'auth.signIn'),
                              busy: _busy,
                              onPressed: _busy ? null : _submitEmail,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: Divider(color: c.borderSubtle)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              context.t('auth.or'),
                              style: TextStyle(fontSize: 12, color: c.textMuted),
                            ),
                          ),
                          Expanded(child: Divider(color: c.borderSubtle)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _googleSignIn,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.controlRadius),
                          ),
                        ),
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 24),
                        label: Text(context.t('auth.google')),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          TextButton(
                            onPressed: () =>
                                _openLegal(LegalDocType.privacyPolicy),
                            child: Text(context.t('legal.privacy')),
                          ),
                          Text('·', style: TextStyle(color: c.textMuted)),
                          TextButton(
                            onPressed: () => _openLegal(LegalDocType.termsOfUse),
                            child: Text(context.t('legal.terms')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthTabPill extends StatelessWidget {
  const _AuthTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Expanded(
      child: Material(
        color: selected ? c.surfaceElevated : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? c.textPrimary : c.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
