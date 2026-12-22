import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/verification/verification_decision_engine.dart';
import '../../core/verification/verification_service.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import 'verification_widgets.dart';

/// Ekran 3 — İlk kurulum doğrulaması (Gün 1).
class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key, required this.test});
  final ActiveTest test;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final ImagePicker _picker = ImagePicker();
  VerificationOutcome? _outcome;
  bool _running = false;
  String? _pickError;

  @override
  void initState() {
    super.initState();
    if (widget.test.sessionCode == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.app.newSessionCode(widget.test);
      });
    }
  }

  Future<void> _pickAndVerify() async {
    setState(() {
      _running = true;
      _pickError = null;
    });
    final app = context.app;
    final errMsg = context.t('verify.pickError');
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked == null) {
        if (mounted) setState(() => _running = false);
        return;
      }
      final bytes = await picked.readAsBytes();
      final outcome = await app.evaluatePickedImage(
        test: widget.test,
        checkpoint: 1,
        sourcePath: picked.path,
        imageBytes: bytes,
      );
      if (!mounted) return;
      setState(() {
        _outcome = outcome;
        _running = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pickError = errMsg;
        _running = false;
      });
    }
  }

  Future<void> _runScenario(VerificationScenario scenario) async {
    setState(() {
      _running = true;
      _pickError = null;
    });
    final outcome = await context.app.evaluateScenario(
      test: widget.test,
      checkpoint: 1,
      scenario: scenario,
    );
    if (!mounted) return;
    setState(() {
      _outcome = outcome;
      _running = false;
    });
  }

  Future<void> _complete() async {
    final app = context.app;
    final test = widget.test;
    var outcome = _outcome;
    if (test.listing.verificationMode == VerificationMode.screenshotOcr &&
        outcome == null) {
      outcome = await app.evaluateScenario(
        test: test,
        checkpoint: 1,
        scenario: VerificationScenario.clean,
      );
      if (mounted) setState(() => _outcome = outcome);
    }
    if (outcome != null && outcome.decision == VerificationDecision.rejected) {
      return;
    }
    await app.completeCheckpoint(
      test,
      1,
      CheckinEntry(
        day: 1,
        crash: CrashReport.none,
        feedback: '',
        dHash: outcome?.dHash,
        verificationDecision: outcome?.decision ?? VerificationDecision.passed,
        reasonCode: outcome?.reasonCode ?? VerificationReasonCode.ok,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final test = widget.test;
    final done = test.done.containsKey(1);
    final state = test.stateOf(1);
    final rejected = _outcome?.decision == VerificationDecision.rejected;
    final canVerify = !done &&
        !rejected &&
        test.status == TestStatus.active &&
        (state == CheckpointState.open || state == CheckpointState.delayed);
    final first = pointsFor(test.listing.reward, 1);
    final rest = test.listing.reward - first;
    final mode = test.listing.verificationMode;

    return Scaffold(
      appBar: AppBar(title: Text(context.t('verify.title'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            CheckpointAppHeader(
              listing: test.listing,
              day: test.day,
              subtitle: context.t('verify.title'),
            ),
            if (mode == VerificationMode.sdkCode) ...[
              SectionHeader(context.t('verify.code')),
              AppCard(
                child: Column(
                  children: [
                    Text(
                      test.sessionCode ?? '—',
                      style: kMono.copyWith(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 4,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.t('verify.hintSdk'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.textSecondary, fontSize: 13),
                    ),
                    if (!done) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => app.newSessionCode(test),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(context.t('verify.newCode')),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (_pickError != null) ...[
              const SizedBox(height: 12),
              NoticeStrip(text: _pickError!, error: true),
            ],
            if (mode == VerificationMode.screenshotOcr && !done)
              ScreenshotVerificationSection(
                checkpointDay: 1,
                outcome: _outcome,
                busy: _running,
                pointsForCheckpoint: first,
                onPickImage: _pickAndVerify,
                onRunScenario: _runScenario,
              ),
            SectionHeader(context.t('verify.split')),
            AppCard(
              child: Column(
                children: [
                  KeyValueRow(context.t('wallet.available'), '+$first',
                      mono: true),
                  KeyValueRow(context.t('wallet.locked'), '+$rest', mono: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (done) ...[
              AppCard(
                borderColor: c.accentGreen.withValues(alpha: 0.6),
                backgroundColor: c.accentGreen.withValues(alpha: 0.08),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded,
                        color: c.accentGreen, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.t('verify.done', {'a': '$first', 'b': '$rest'}),
                        style: TextStyle(color: c.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  app.goTab(1);
                  Navigator.of(context).pop();
                },
                child: Text(context.t('verify.back')),
              ),
            ] else ...[
              PrimaryActionButton(
                label: context.t('verify.complete'),
                onPressed: canVerify ? _complete : null,
              ),
              if (!canVerify && !rejected) ...[
                const SizedBox(height: 10),
                Text(
                  context.t('checkin.notOpen'),
                  style: TextStyle(color: c.textSecondary),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
