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

  var selected = ReportReason.spam;
  final detailsCtrl = TextEditingController();

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text(ctx.t('moderation.title')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                targetLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final reason in ReportReason.values)
                InkWell(
                  onTap: () => setLocal(() => selected = reason),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(
                          selected == reason
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(ctx.t('moderation.reason.${reason.name}')),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: detailsCtrl,
                minLines: 2,
                maxLines: 4,
                maxLength: 240,
                decoration: InputDecoration(
                  labelText: ctx.t('moderation.details'),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.t('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.t('moderation.submit')),
          ),
        ],
      ),
    ),
  );

  final details = detailsCtrl.text.trim();
  detailsCtrl.dispose();
  if (confirmed != true || !context.mounted) return;

  final submittedMsg = context.t('moderation.submitted');
  final dupMsg = context.t('moderation.duplicate');
  final failedMsg = context.t('moderation.failed');

  final result = await app.submitContentReport(
    targetType: targetType,
    targetId: targetId,
    reason: selected,
    details: details,
  );

  final msg = switch (result) {
    ReportResult.submitted => submittedMsg,
    ReportResult.duplicate => dupMsg,
    ReportResult.failed => failedMsg,
  };
  messenger.showSnackBar(SnackBar(content: Text(msg)));
}
