import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';

/// Yeni sürüm çıktığında üst çubuğun hemen altında görünen sakin güncelleme şeridi.
class OptionalUpdateBanner extends StatelessWidget {
  const OptionalUpdateBanner({
    super.key,
    required this.config,
    required this.onUpdate,
    required this.onDismiss,
  });

  final AppVersionConfig config;
  final VoidCallback onUpdate;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        borderColor: c.accent.withValues(alpha: 0.35),
        child: Row(
          children: [
            Icon(Icons.system_update_rounded, size: 20, color: c.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.t('update.bannerTitle', {'v': config.latestVersion}),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                onUpdate();
              },
              child: Text(
                context.t('update.bannerAction'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: c.accent,
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.close_rounded, size: 18, color: c.textMuted),
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
              onPressed: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}

/// Uygulama sürümü `min_supported_version` altındaysa gösterilen zorunlu güncelleme ekranı.
class ForceUpdateScreen extends StatelessWidget {
  const ForceUpdateScreen({super.key, required this.config});

  final AppVersionConfig config;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AppCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        Icons.system_update_rounded,
                        size: 30,
                        color: c.accent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.t('update.forceTitle'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.t('update.forceBody', {'v': config.latestVersion}),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: c.textSecondary,
                      ),
                    ),
                    if (config.releaseNotes.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('update.forceNotes'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: c.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              config.releaseNotes.trim(),
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: c.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ActionButton(
                      label: context.t('update.action'),
                      icon: Icons.open_in_new_rounded,
                      onPressed: () async {
                        HapticFeedback.lightImpact();
                        final url = config.updateUrl.trim();
                        if (url.startsWith('https://')) {
                          await app.linkLauncher.openUrl(url);
                        } else if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(context.t('update.noLink'))),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
