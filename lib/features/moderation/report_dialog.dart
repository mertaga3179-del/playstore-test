import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../models/models.dart';

/// Sade topluluk güvenliği (UGC) şikâyet penceresi.
Future<void> showContentReportDialog(
  BuildContext context, {
  required ReportTargetType targetType,
  required String targetId,
  required String targetLabel,
}) async {
  final app = context.app;
  final messenger = ScaffoldMessenger.of(context);

  if (app.hasReported(targetType, targetId)) {
    messenger.showSnackBar(
      SnackBar(content: Text(context.t('moderation.duplicate'))),
    );
    return;
  }

  final payload = await showDialog<({ReportReason reason, String details})>(
    context: context,
    builder: (_) => _ContentReportDialog(targetLabel: targetLabel),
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

class _ContentReportDialog extends StatefulWidget {
  const _ContentReportDialog({required this.targetLabel});

  final String targetLabel;

  @override
  State<_ContentReportDialog> createState() => _ContentReportDialogState();
}

class _ContentReportDialogState extends State<_ContentReportDialog> {
  final _detailsCtrl = TextEditingController();
  ReportReason _selected = ReportReason.spam;

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.t('moderation.title')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.targetLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            for (final reason in ReportReason.values)
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selected = reason);
                },
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(
                          _selected == reason
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.t('moderation.reason.${reason.name}'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: _detailsCtrl,
              minLines: 2,
              maxLines: 4,
              maxLength: 240,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.t('moderation.details'),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t('common.cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            (reason: _selected, details: _detailsCtrl.text.trim()),
          ),
          child: Text(context.t('moderation.submit')),
        ),
      ],
    );
  }
}
