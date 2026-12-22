import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/legal/legal_documents.dart';
import '../../core/reports/qa_report_builder.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../legal/legal_screen.dart';

/// Ekran 7 — 14. gün final / QA raporu + Ayarlar + Yasal + Hesap Silme.
class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  String _buildReport(BuildContext context, ActiveTest t) {
    final data = QaReportBuilder.fromActiveTest(t);
    return QaReportBuilder.build(data, context.app.lang);
  }

  void _openLegal(BuildContext context, LegalDocType type) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LegalScreen(type: type)),
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final app = context.app;
    final requiredWord = context.t('delete.keyword');
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final matches =
              controller.text.trim().toUpperCase() == requiredWord.toUpperCase();
          return AlertDialog(
            title: Text(ctx.t('delete.title')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ctx.t('delete.warning')),
                const SizedBox(height: 12),
                Text(
                  ctx.t('delete.prompt', {'word': requiredWord}),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  autofocus: true,
                  onChanged: (_) => setLocal(() {}),
                  decoration: InputDecoration(hintText: requiredWord),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(ctx.t('common.cancel')),
              ),
              FilledButton(
                onPressed:
                    matches ? () => Navigator.of(ctx).pop(true) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                  foregroundColor: Theme.of(ctx).colorScheme.onError,
                ),
                child: Text(ctx.t('delete.confirm')),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();
    if (confirmed == true) {
      await app.deleteAccount();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final cs = Theme.of(context).colorScheme;
    final completed =
        app.tests.where((t) => t.status == TestStatus.completed).toList();
    ActiveTest? selected;
    for (final t in completed) {
      if (t.id == app.reportTestId) selected = t;
    }
    selected ??= completed.isEmpty ? null : completed.last;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const WalletBar(),
        SectionTitle(context.t('report.title')),
        if (selected == null)
          Panel(child: Text(context.t('report.empty')))
        else ...[
          if (completed.length > 1)
            Wrap(
              spacing: 8,
              children: [
                for (final t in completed)
                  ChoiceChip(
                    label: Text(t.listing.name),
                    selected: t.id == selected.id,
                    onSelected: (_) => app.openReport(t.id),
                  ),
              ],
            ),
          Panel(
            child: Column(
              children: [
                KeyValueRow(context.t('report.app'), selected.listing.name),
                KeyValueRow(context.t('report.checks'),
                    '${selected.done.length}/${kCheckpoints.length}',
                    mono: true),
                KeyValueRow(context.t('active.earned'),
                    '${selected.earned} ${context.t('common.pts')}',
                    mono: true),
                KeyValueRow(context.t('wallet.trust'), '${app.wallet.trust}%',
                    mono: true),
              ],
            ),
          ),
          SectionTitle(context.t('report.consoleSummary')),
          Panel(
            child: SelectableText(
              _buildReport(context, selected),
              style: kMono.copyWith(fontSize: 13, height: 1.5),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.copy, size: 18),
            label: Text(context.t('report.copy')),
            onPressed: () async {
              final text = _buildReport(context, selected!);
              final messenger = ScaffoldMessenger.of(context);
              final msg = context.t('common.copied');
              await Clipboard.setData(ClipboardData(text: text));
              messenger.showSnackBar(SnackBar(content: Text(msg)));
            },
          ),
        ],
        SectionTitle(context.t('settings.title')),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('settings.language'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<AppLang>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: AppLang.tr, label: Text('Türkçe')),
                  ButtonSegment(value: AppLang.en, label: Text('English')),
                ],
                selected: {app.lang},
                onSelectionChanged: (s) => app.setLang(s.first),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('settings.dark')),
                value: app.themeMode == ThemeMode.dark,
                onChanged: app.setDark,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('settings.reminders')),
                subtitle: Text(
                  context.t('settings.remindersHint'),
                  style: TextStyle(fontSize: 12, color: cs.secondary),
                ),
                value: app.remindersEnabled,
                onChanged: app.setRemindersEnabled,
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.privacy_tip_outlined, size: 20),
                title: Text(context.t('legal.privacy')),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () => _openLegal(context, LegalDocType.privacyPolicy),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.gavel_outlined, size: 20),
                title: Text(context.t('legal.terms')),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () => _openLegal(context, LegalDocType.termsOfUse),
              ),
              const Divider(),
              const SizedBox(height: 6),
              KeyValueRow(context.t('settings.support'), AppConfig.supportEmail,
                  mono: true),
              const SizedBox(height: 6),
              Text(context.t('settings.purpose'),
                  style: TextStyle(fontSize: 13, color: cs.secondary)),
            ],
          ),
        ),
        SectionTitle(context.t('account.title')),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (app.currentUser != null) ...[
                KeyValueRow(context.t('auth.email'), app.currentUser!.email,
                    mono: true),
                KeyValueRow(context.t('account.provider'),
                    app.currentUser!.provider.name),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: app.signOut,
                      child: Text(context.t('account.signOut')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.error,
                        side: BorderSide(color: cs.error),
                      ),
                      onPressed: () => _confirmDeleteAccount(context),
                      child: Text(context.t('delete.button')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
