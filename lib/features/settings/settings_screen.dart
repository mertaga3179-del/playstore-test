import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/legal/legal_documents.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../active_tests/active_tests_screen.dart';
import '../legal/legal_screen.dart';

/// Ayrı, modern koyu gruplandırılmış Ayarlar ekranı.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.supportEmailOverride});

  /// Testlerde gerçek dışı sabitleri bozmadan uzun destek e-postası doğrulamak için.
  final String? supportEmailOverride;

  void _openLegal(BuildContext context, LegalDocType type) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LegalScreen(type: type)),
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final app = context.app;
    final navigator = Navigator.of(context);
    final requiredWord = context.t('delete.keyword');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteAccountDialog(requiredWord: requiredWord),
    );
    if (confirmed == true) {
      await app.deleteAccount();
      if (navigator.canPop()) {
        navigator.popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final supportEmail = supportEmailOverride ?? AppConfig.supportEmail;
    final hasPublicSupport = AppConfig.isConfiguredPublicValue(supportEmail);

    return Scaffold(
      appBar: AppBar(title: Text(context.t('settings.title'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Görünüm ve Dil
            SectionHeader(context.t('settings.sectionAppearance')),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.t('settings.dark')),
                    value: app.themeMode == ThemeMode.dark,
                    onChanged: app.setDark,
                  ),
                  Divider(color: c.borderSubtle),
                  const SizedBox(height: 8),
                  Text(
                    context.t('settings.language'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(context.t('settings.langSystem')),
                        selected:
                            app.langPreference == AppLangPreference.system,
                        onSelected: (_) =>
                            app.setLangPreference(AppLangPreference.system),
                      ),
                      ChoiceChip(
                        label: Text(context.t('settings.langTr')),
                        selected: app.langPreference == AppLangPreference.tr,
                        onSelected: (_) =>
                            app.setLangPreference(AppLangPreference.tr),
                      ),
                      ChoiceChip(
                        label: Text(context.t('settings.langEn')),
                        selected: app.langPreference == AppLangPreference.en,
                        onSelected: (_) =>
                            app.setLangPreference(AppLangPreference.en),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Bildirimler
            SectionHeader(context.t('settings.sectionNotifications')),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('settings.reminders')),
                subtitle: Text(
                  context.t('settings.remindersHint'),
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                value: app.remindersEnabled,
                onChanged: app.setRemindersEnabled,
              ),
            ),

            // Yasal ve Destek
            SectionHeader(context.t('settings.sectionLegal')),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined, size: 20),
                    title: Text(context.t('legal.privacy')),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () => _openLegal(context, LegalDocType.privacyPolicy),
                  ),
                  Divider(height: 1, color: c.borderSubtle),
                  ListTile(
                    leading: const Icon(Icons.gavel_outlined, size: 20),
                    title: Text(context.t('legal.terms')),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () => _openLegal(context, LegalDocType.termsOfUse),
                  ),
                  Divider(height: 1, color: c.borderSubtle),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    child: hasPublicSupport
                        ? Row(
                            children: [
                              Icon(Icons.support_agent_rounded,
                                  size: 20, color: c.textSecondary),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.t('settings.support'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      supportEmail,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      softWrap: false,
                                      style: kMono.copyWith(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: context.t('common.copy'),
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                onPressed: () async {
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  final msg = context.t('common.copied');
                                  await Clipboard.setData(
                                    ClipboardData(text: supportEmail),
                                  );
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(msg)),
                                  );
                                },
                              ),
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.support_agent_rounded,
                                  size: 20, color: c.textSecondary),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.t('settings.support'),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      context.t('settings.supportNote'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 1.4,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),

            // Hesap
            SectionHeader(context.t('settings.sectionAccount')),
            AppCard(
              padding: const EdgeInsets.all(14),
              borderColor: c.accentRed.withValues(alpha: 0.35),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(context.t('delete.button')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: c.accentRed,
                    side: BorderSide(color: c.accentRed.withValues(alpha: 0.6)),
                  ),
                  onPressed: () => _confirmDeleteAccount(context),
                ),
              ),
            ),

            if (kDebugMode) ...[
              const SizedBox(height: 16),
              AppCard(
                padding: EdgeInsets.zero,
                child: Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: false,
                    tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                    childrenPadding:
                        const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    title: Text(
                      context.t('debug.toolsTitle'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: c.textSecondary,
                      ),
                    ),
                    children: const [
                      SizedBox(
                        width: double.infinity,
                        child: DayAdvanceButton(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.requiredWord});

  final String requiredWord;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matches = _controller.text.trim().toUpperCase() ==
        widget.requiredWord.toUpperCase();
    return AlertDialog(
      title: Text(context.t('delete.title')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('delete.warning')),
            const SizedBox(height: 12),
            Text(
              context.t('delete.prompt', {'word': widget.requiredWord}),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: widget.requiredWord),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.t('common.cancel')),
        ),
        FilledButton(
          onPressed: matches ? () => Navigator.of(context).pop(true) : null,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: Text(context.t('delete.confirm')),
        ),
      ],
    );
  }
}
