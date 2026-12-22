import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';

/// İlk açılışta gösterilen 3 adımlı sade tanıtım ekranı.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;

  static const _steps = [
    ('onboard.s1Title', 'onboard.s1Body', Icons.fact_check_outlined),
    ('onboard.s2Title', 'onboard.s2Body', Icons.lock_clock_outlined),
    ('onboard.s3Title', 'onboard.s3Body', Icons.shield_outlined),
  ];

  Future<void> _finish() async {
    await context.app.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final cs = Theme.of(context).colorScheme;
    final (titleKey, bodyKey, icon) = _steps[_step];
    final isLast = _step == _steps.length - 1;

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
          TextButton(
            onPressed: _finish,
            child: Text(context.t('onboard.skip')),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Tag('${_step + 1} / ${_steps.length}', mono: true),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.t('onboard.subtitle'),
                              style:
                                  TextStyle(fontSize: 12, color: cs.secondary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Panel(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icon, size: 32),
                            const SizedBox(height: 16),
                            Text(
                              context.t(titleKey),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              context.t(bodyKey),
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: cs.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          for (var i = 0; i < _steps.length; i++)
                            Expanded(
                              child: Container(
                                height: 3,
                                margin: EdgeInsets.only(
                                    right: i < _steps.length - 1 ? 6 : 0),
                                color: i <= _step ? cs.primary : cs.outline,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (_step > 0) ...[
                    OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: Text(context.t('onboard.back')),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: isLast
                          ? _finish
                          : () => setState(() => _step++),
                      child: Text(context.t(
                          isLast ? 'onboard.start' : 'onboard.next')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
