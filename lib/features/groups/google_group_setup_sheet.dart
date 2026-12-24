import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/motion_widgets.dart';

/// 3 adımlı Google Grubu Kurulum Sihirbazını opak alt sayfa olarak açar.
/// [groupUrl] verilmezse uydurma URL göstermez; genel rehber olarak çalışır.
Future<void> showGoogleGroupSetupSheet(
  BuildContext context, {
  String? groupUrl,
}) {
  final c = AppColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black54,
    backgroundColor: c.surfaceOpaque,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.sheetRadius),
      ),
    ),
    builder: (_) => GoogleGroupSetupSheet(groupUrl: groupUrl),
  );
}

class GoogleGroupSetupSheet extends StatefulWidget {
  const GoogleGroupSetupSheet({super.key, this.groupUrl});

  final String? groupUrl;

  @override
  State<GoogleGroupSetupSheet> createState() => _GoogleGroupSetupSheetState();
}

class _GoogleGroupSetupSheetState extends State<GoogleGroupSetupSheet> {
  int _step = 0;
  bool _step1Checked = false;
  bool _step3Checked = false;
  bool _linkOpened = false;
  int _syncSecondsLeft = 0;
  Timer? _syncTimer;

  String? get _validGroupUrl {
    final raw = widget.groupUrl?.trim() ?? '';
    if (raw.isEmpty) return null;
    if (!raw.startsWith('https://')) return null;
    if (raw.toLowerCase().contains('example.com') ||
        raw.toLowerCase().contains('/g/example')) {
      return null;
    }
    return raw;
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  void _startCalmSyncCountdown() {
    _syncTimer?.cancel();
    setState(() {
      _linkOpened = true;
      _syncSecondsLeft = 5;
    });
    _syncTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_syncSecondsLeft <= 1) {
        timer.cancel();
        setState(() => _syncSecondsLeft = 0);
      } else {
        setState(() => _syncSecondsLeft--);
      }
    });
  }

  Future<void> _openGroupUrl() async {
    final url = _validGroupUrl;
    if (url == null) return;
    HapticFeedback.selectionClick();
    _startCalmSyncCountdown();
    await context.app.openExternalUrl(url);
  }

  Future<void> _copyGroupUrl() async {
    final url = _validGroupUrl;
    if (url == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final msg = context.t('ggSetup.s2Copied');
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    HapticFeedback.lightImpact();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    await context.app.markGoogleGroupSetupDone();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final progress = (_step + 1) / 3.0;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    return Material(
      color: c.surfaceOpaque,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.sheetRadius),
        ),
        side: BorderSide(color: c.borderSubtle, width: 1),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: c.borderStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.t('ggSetup.title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.t('ggSetup.stepCounter', {
                              'a': '${_step + 1}',
                              'b': '3',
                            }),
                            style: kMono.copyWith(
                              fontSize: 12,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.t('common.close'),
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      icon: Icon(Icons.close_rounded, color: c.textSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SmoothProgressBar(
                  progress: progress,
                  activeColor: c.accent,
                  trackColor: c.surfaceTrack,
                  height: 4,
                ),
              ),
              const SizedBox(height: 12),
              const HairlineDivider(),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: KeyedSubtree(
                      key: ValueKey('gg-step-$_step'),
                      child: switch (_step) {
                        0 => _buildStep1(context),
                        1 => _buildStep2(context),
                        _ => _buildStep3(context),
                      },
                    ),
                  ),
                ),
              ),
              const HairlineDivider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                child: Row(
                  children: [
                    if (_step > 0) ...[
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() => _step--);
                          },
                          child: Text(context.t('ggSetup.back')),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
                      child: _step < 2
                          ? ActionButton(
                              label: context.t('ggSetup.next'),
                              onPressed: (_step == 0 && !_step1Checked)
                                  ? null
                                  : () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _step++);
                                    },
                            )
                          : ActionButton(
                              label: context.t('ggSetup.done'),
                              onPressed: _step3Checked ? _finish : null,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.t('ggSetup.s1Title'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('ggSetup.s1Body'),
          style: TextStyle(
            fontSize: 13.5,
            height: 1.48,
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        _WizardCheckRow(
          checked: _step1Checked,
          label: context.t('ggSetup.s1Check'),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _step1Checked = !_step1Checked);
          },
        ),
      ],
    );
  }

  Widget _buildStep2(BuildContext context) {
    final c = AppColors.of(context);
    final url = _validGroupUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t('ggSetup.s2Title'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('ggSetup.s2Body'),
          style: TextStyle(
            fontSize: 13.5,
            height: 1.48,
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        if (url != null) ...[
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: _openGroupUrl,
            icon: const Icon(Icons.open_in_new_rounded, size: 17),
            label: Text(context.t('ggSetup.s2OpenBtn')),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _copyGroupUrl,
            icon: Icon(Icons.copy_rounded, size: 16, color: c.textSecondary),
            label: Text(
              context.t('ggSetup.s2CopyBtn'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
          ),
          if (_linkOpened) ...[
            const SizedBox(height: 10),
            Text(
              _syncSecondsLeft > 0
                  ? context.t('ggSetup.s2SyncNotice', {
                      's': '$_syncSecondsLeft',
                    })
                  : context.t('ggSetup.s2SyncReady'),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: _syncSecondsLeft > 0 ? c.textSecondary : c.statusSuccess,
              ),
            ),
          ],
        ] else
          Text(
            context.t('ggSetup.s2NoUrl'),
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: c.textMuted,
            ),
          ),
      ],
    );
  }

  Widget _buildStep3(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.t('ggSetup.s3Title'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        _WizardBullet(context.t('ggSetup.s3B1')),
        const SizedBox(height: 8),
        _WizardBullet(context.t('ggSetup.s3B2')),
        const SizedBox(height: 8),
        _WizardBullet(context.t('ggSetup.s3B3')),
        const SizedBox(height: 16),
        _WizardCheckRow(
          checked: _step3Checked,
          label: context.t('ggSetup.s3Check'),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _step3Checked = !_step3Checked);
          },
        ),
      ],
    );
  }
}

class _WizardCheckRow extends StatelessWidget {
  const _WizardCheckRow({
    required this.checked,
    required this.label,
    required this.onTap,
  });

  final bool checked;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: checked ? c.statusSuccess : c.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: checked ? c.statusSuccess : c.borderStrong,
                    width: 1.4,
                  ),
                ),
                child: AnimatedCheckMark(
                  checked: checked,
                  color: c.onAccent,
                  size: 14,
                  strokeWidth: 2.2,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WizardBullet extends StatelessWidget {
  const _WizardBullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: c.textMuted,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: c.textBody,
            ),
          ),
        ),
      ],
    );
  }
}
