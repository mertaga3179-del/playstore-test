import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';

/// Opak arka plan ve `Colors.black54` karartmalı topluluk güvenliği (UGC) şikâyet alt sayfası.
Future<void> showContentReportDialog(
  BuildContext context, {
  required ReportTargetType targetType,
  required String targetId,
  required String targetLabel,
}) async {
  final app = context.app;
  final c = AppColors.of(context);
  final messenger = ScaffoldMessenger.of(context);

  if (app.hasReported(targetType, targetId)) {
    messenger.showSnackBar(
      SnackBar(content: Text(context.t('moderation.duplicate'))),
    );
    return;
  }

  final payload =
      await showModalBottomSheet<({ReportReason reason, String details})>(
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
    builder: (_) => _ContentReportSheet(targetLabel: targetLabel),
  );
  if (payload == null || !context.mounted) return;

  final submittedMsg = context.t('moderation.submitted');
  final dupMsg = context.t('moderation.duplicate');
  final failedMsg = context.t('moderation.failed');

  final result = await app.submitContentReport(
    targetType: targetType,
    targetId: targetId,
    reason: payload.reason,
    details: payload.details,
  );
  if (!context.mounted) return;

  final msg = switch (result) {
    ReportResult.submitted => submittedMsg,
    ReportResult.duplicate => dupMsg,
    ReportResult.failed => failedMsg,
  };
  if (result == ReportResult.submitted) {
    HapticFeedback.lightImpact();
  }
  messenger.showSnackBar(SnackBar(content: Text(msg)));
}

class _ContentReportSheet extends StatefulWidget {
  const _ContentReportSheet({required this.targetLabel});

  final String targetLabel;

  @override
  State<_ContentReportSheet> createState() => _ContentReportSheetState();
}

class _ContentReportSheetState extends State<_ContentReportSheet> {
  final _detailsCtrl = TextEditingController();
  ReportReason _selected = ReportReason.spam;

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    return Material(
      color: c.surfaceOpaque,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.sheetRadius),
        ),
        side: BorderSide(color: c.borderStrong, width: 1),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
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
                              context.t('moderation.title'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.targetLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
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
                const HairlineDivider(),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final reason in ReportReason.values) ...[
                          _ReasonOptionCard(
                            label:
                                context.t('moderation.reason.${reason.name}'),
                            selected: _selected == reason,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selected = reason);
                            },
                          ),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 4),
                        TextField(
                          controller: _detailsCtrl,
                          minLines: 2,
                          maxLines: 4,
                          maxLength: 240,
                          textInputAction: TextInputAction.done,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: c.surfaceElevated,
                            labelText: context.t('moderation.details'),
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ActionButton(
                          label: context.t('moderation.submit'),
                          onPressed: () => Navigator.of(context).pop(
                            (reason: _selected, details: _detailsCtrl.text.trim()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReasonOptionCard extends StatelessWidget {
  const _ReasonOptionCard({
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
    return Material(
      color: selected ? c.successSoft : c.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? c.successBorder : c.borderSubtle,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: selected ? c.statusSuccess : c.surfaceCard,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: selected ? c.statusSuccess : c.borderStrong,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: Colors.white,
                      )
                    : null,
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
