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

/// Sade, ince ayırıcılı Ayarlar ekranı.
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
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _SectionLabel(context.t('settings.sectionAppearance')),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(context.t('settings.dark')),
              value: app.themeMode == ThemeMode.dark,
              onChanged: app.setDark,
            ),
            const HairlineDivider(indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('settings.language'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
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
            const HairlineDivider(),

            _SectionLabel(context.t('settings.sectionNotifications')),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(context.t('settings.reminders')),
              subtitle: Text(
                context.t('settings.remindersHint'),
                style: TextStyle(fontSize: 12.5, color: c.textSecondary),
              ),
              value: app.remindersEnabled,
              onChanged: app.setRemindersEnabled,
            ),
            const HairlineDivider(),

            _SectionLabel(context.t('settings.sectionLegal')),
            ListRow(
              leading: Icon(
                Icons.privacy_tip_outlined,
                size: 20,
                color: c.textSecondary,
              ),
              title: context.t('legal.privacy'),
              trailing: Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: c.textMuted,
              ),
              onTap: () => _openLegal(context, LegalDocType.privacyPolicy),
            ),
            const HairlineDivider(indent: 16, endIndent: 16),
            ListRow(
              leading: Icon(
                Icons.gavel_outlined,
                size: 20,
                color: c.textSecondary,
              ),
              title: context.t('legal.terms'),
              trailing: Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: c.textMuted,
              ),
              onTap: () => _openLegal(context, LegalDocType.termsOfUse),
            ),
            const HairlineDivider(indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: hasPublicSupport
                  ? Row(
                      children: [
                        Icon(
                          Icons.support_agent_rounded,
                          size: 20,
                          color: c.textSecondary,
                        ),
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
                            final messenger = ScaffoldMessenger.of(context);
                            final msg = context.t('common.copied');
                            await Clipboard.setData(
                              ClipboardData(text: supportEmail),
                            );
                            if (!context.mounted) return;
                            HapticFeedback.lightImpact();
                            messenger.showSnackBar(SnackBar(content: Text(msg)));
                          },
                        ),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.support_agent_rounded,
                          size: 20,
                          color: c.textSecondary,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.t('settings.support'),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                context.t('settings.supportNote'),
                                style: TextStyle(
                                  fontSize: 13,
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
            const HairlineDivider(),

            _SectionLabel(context.t('settings.sectionAccount')),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(context.t('delete.button')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: c.statusError,
                    side: BorderSide(
                      color: c.statusError.withValues(alpha: 0.5),
                    ),
                  ),
                  onPressed: () => _confirmDeleteAccount(context),
                ),
              ),
            ),

            if (kDebugMode) ...[
              const HairlineDivider(),
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: false,
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  title: Text(
                    context.t('debug.toolsTitle'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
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
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: c.textSecondary,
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
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.characters,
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
