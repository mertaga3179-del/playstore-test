import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/verification/verification_decision_engine.dart';
import '../../core/verification/verification_service.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../active_tests/active_tests_screen.dart';
import '../report/qa_reports_screen.dart';
import '../verification/verification_widgets.dart';

/// Ekran 5 — Ara kontrol ve kısa QA (Gün 4, 7, 11, 14).
class CheckinScreen extends StatefulWidget {
  const CheckinScreen({super.key, required this.test, required this.checkpoint});
  final ActiveTest test;
  final int checkpoint;

  @override
  State<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends State<CheckinScreen> {
  final _feedback = TextEditingController();
  final _picker = ImagePicker();
  bool _hadIssue = false;
  CrashReport _issueKind = CrashReport.freeze;
  bool _usedApp = false;
  bool _running = false;
  VerificationOutcome? _outcome;
  String? _error;

  bool get _qaRequired => widget.checkpoint == 7 || widget.checkpoint == 14;
  bool get _isOcrMode =>
      widget.test.listing.verificationMode == VerificationMode.screenshotOcr;

  @override
  void dispose() {
    _feedback.dispose();
    super.dispose();
  }

  Future<void> _pickAndVerify() async {
    setState(() {
      _running = true;
      _error = null;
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
        checkpoint: widget.checkpoint,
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
        _error = errMsg;
        _running = false;
      });
    }
  }

  Future<void> _runScenario(VerificationScenario scenario) async {
    setState(() {
      _running = true;
      _error = null;
    });
    final outcome = await context.app.evaluateScenario(
      test: widget.test,
      checkpoint: widget.checkpoint,
      scenario: scenario,
    );
    if (!mounted) return;
    setState(() {
      _outcome = outcome;
      _running = false;
    });
  }

  Future<void> _submit() async {
    final text = _feedback.text.trim();
    String? err;
    if (!_usedApp) {
      err = context.t('checkin.errUsed');
    } else if (_qaRequired && text.length < AppConfig.minFeedbackChars) {
      err = context.t('checkin.errFeedback',
          {'n': '${AppConfig.minFeedbackChars}'});
    } else if (_isOcrMode &&
        _outcome != null &&
        _outcome!.decision == VerificationDecision.rejected) {
      err = context.t(_outcome!.reasonCode.l10nKey);
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }

    final app = context.app;
    var outcome = _outcome;
    if (_isOcrMode && outcome == null) {
      outcome = await app.evaluateScenario(
        test: widget.test,
        checkpoint: widget.checkpoint,
        scenario: VerificationScenario.clean,
      );
      if (mounted) setState(() => _outcome = outcome);
    }
    if (outcome != null && outcome.decision == VerificationDecision.rejected) {
      if (mounted) {
        setState(() => _error = context.t(outcome!.reasonCode.l10nKey));
      }
      return;
    }

    if (!mounted) return;
    final msg = outcome?.decision == VerificationDecision.suspicious
        ? context.t('checkin.savedSuspicious')
        : context.t('checkin.saved');
    final notOpen = context.t('checkin.notOpen');
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await app.completeCheckpoint(
      widget.test,
      widget.checkpoint,
      CheckinEntry(
        day: widget.checkpoint,
        crash: _hadIssue ? _issueKind : CrashReport.none,
        feedback: text,
        dHash: outcome?.dHash,
        verificationDecision: outcome?.decision ?? VerificationDecision.passed,
        reasonCode: outcome?.reasonCode ?? VerificationReasonCode.ok,
      ),
    );
    if (!ok) {
      if (mounted) setState(() => _error = notOpen);
      return;
    }
    final finished = widget.test.status == TestStatus.completed;
    if (finished) {
      app.openReport(widget.test.id);
      navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => QaReportsScreen(initialListingId: widget.test.id),
        ),
      );
    } else {
      navigator.pop();
      app.goTab(1);
    }
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final test = widget.test;
    final cp = widget.checkpoint;
    final state = test.stateOf(cp);
    final open = test.status == TestStatus.active &&
        test.nextCheckpoint == cp &&
        (state == CheckpointState.open || state == CheckpointState.delayed);
    final pts = pointsFor(test.listing.reward, cp);
    final len = _feedback.text.trim().length;
    final rejected = _outcome?.decision == VerificationDecision.rejected;

    return Scaffold(
      appBar: AppBar(title: Text(context.t('checkin.title', {'d': '$cp'}))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            CheckpointAppHeader(
              listing: test.listing,
              day: cp,
              subtitle: countdownText(context, test),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  StepBar(test: test),
                  const SizedBox(height: 12),
                  KeyValueRow(context.t('checkin.share'),
                      '%${kCheckpointPercent[cp]}',
                      mono: true),
                  KeyValueRow(context.t('checkin.points'),
                      '+$pts ${context.t('common.pts')}',
                      mono: true),
                  if (state == CheckpointState.delayed)
                    KeyValueRow(context.t('checkin.extension'),
                        context.t('checkin.extensionUse')),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (state == CheckpointState.delayed)
              NoticeStrip(
                title: context.t('active.riskTitle'),
                text: context.t('active.riskText'),
              ),
            if (_error != null) NoticeStrip(text: _error!, error: true),
            if (!open)
              AppCard(
                child: Text(context.t(state == CheckpointState.done
                    ? 'checkin.alreadyDone'
                    : 'checkin.notOpen')),
              )
            else ...[
              if (_isOcrMode)
                ScreenshotVerificationSection(
                  checkpointDay: cp,
                  outcome: _outcome,
                  busy: _running,
                  pointsForCheckpoint: pts,
                  onPickImage: _pickAndVerify,
                  onRunScenario: _runScenario,
                )
              else ...[
                SectionHeader(context.t('verify.sdkV2Title')),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusPill(context.t('verify.sdkV2Title'),
                          color: c.accentBlueLight),
                      const SizedBox(height: 8),
                      Text(context.t('verify.sdkV2Info')),
                    ],
                  ),
                ),
              ],
              SectionHeader(context.t('checkin.qa')),
              AppCard(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _usedApp,
                      onChanged: (v) => setState(() => _usedApp = v ?? false),
                      title: Text(context.t('checkin.usedApp')),
                    ),
                    Divider(color: c.borderSubtle),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.t('checkin.issueToggle')),
                      value: _hadIssue,
                      onChanged: (v) => setState(() => _hadIssue = v),
                    ),
                    if (_hadIssue) ...[
                      const SizedBox(height: 6),
                      Text(
                        context.t('checkin.issueType'),
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<CrashReport>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment(
                              value: CrashReport.freeze,
                              label: Text(context.t('crash.freeze')),
                            ),
                            ButtonSegment(
                              value: CrashReport.crash,
                              label: Text(context.t('crash.crash')),
                            ),
                          ],
                          selected: {_issueKind},
                          onSelectionChanged: (s) =>
                              setState(() => _issueKind = s.first),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _feedback,
                      minLines: 4,
                      maxLines: 7,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: context.t(_qaRequired
                            ? 'checkin.feedback'
                            : 'checkin.feedbackOpt'),
                        alignLabelWithHint: true,
                        helperText: _qaRequired
                            ? context.t('checkin.minCharsHint', {
                                'n': '${AppConfig.minFeedbackChars}',
                                'len': '$len',
                              })
                            : null,
                        helperStyle: kMono.copyWith(
                          color: _qaRequired && len >= AppConfig.minFeedbackChars
                              ? c.accentGreen
                              : c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PrimaryActionButton(
                label: context.t('checkin.submit'),
                onPressed: rejected ? null : _submit,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
