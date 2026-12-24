import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';

/// Uygulama içi bildirim kutusu (üst çubuktaki zil ikonu).
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final items = app.inboxNotifications;
    final unread = app.unreadNotificationCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('notif.title')),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                app.markAllNotificationsRead();
              },
              child: Text(
                context.t('notif.markAllRead'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: c.accent,
                ),
              ),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: c.surfaceElevated,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: c.borderSubtle),
                        ),
                        child: Icon(
                          Icons.notifications_none_rounded,
                          size: 28,
                          color: c.textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        context.t('notif.emptyTitle'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.t('notif.emptySub'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                itemCount: items.length + (!AppConfig.isSupabaseConfigured ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (!AppConfig.isSupabaseConfigured && index == 0) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: RewardChip.amber(
                        context,
                        context.t('common.sampleDemoData'),
                      ),
                    );
                  }
                  final item = items[
                      !AppConfig.isSupabaseConfigured ? index - 1 : index];
                  return _NotificationCard(
                    item: item,
                    timeLabel: _formatRelative(context, item.createdAt, app.now),
                    onTap: () async {
                      HapticFeedback.selectionClick();
                      await app.markNotificationRead(item.id);
                      app.handleNotificationRoute(item.route);
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                  );
                },
              ),
      ),
    );
  }

  String _formatRelative(
    BuildContext context,
    DateTime createdAt,
    DateTime now,
  ) {
    final diff = now.difference(createdAt);
    if (diff.inMinutes < 1) return context.t('notif.justNow');
    if (diff.inMinutes < 60) {
      return context.t('notif.minsAgo', {'n': '${diff.inMinutes}'});
    }
    if (diff.inHours < 24) {
      return context.t('notif.hoursAgo', {'n': '${diff.inHours}'});
    }
    return context.t('notif.daysAgo', {'n': '${diff.inDays}'});
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.timeLabel,
    required this.onTap,
  });

  final AppNotificationItem item;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (icon, tint, softBg, chKey) = switch (item.channel) {
      NotificationChannel.group => (
          Icons.groups_rounded,
          c.accent,
          c.accentSoft,
          'notif.chGroup',
        ),
      NotificationChannel.update => (
          Icons.system_update_rounded,
          c.statusSuccess,
          c.successSoft,
          'notif.chUpdate',
        ),
      NotificationChannel.campaign => (
          Icons.auto_awesome_rounded,
          c.statusWarn,
          c.warnSoft,
          'notif.chCampaign',
        ),
    };

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: item.isRead
          ? c.borderSubtle
          : c.accent.withValues(alpha: c.isDark ? 0.36 : 0.28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: softBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: tint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.t(chKey),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: tint,
                      ),
                    ),
                    Text(
                      '· $timeLabel',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: c.textMuted,
                      ),
                    ),
                    if (!item.isRead)
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: c.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.body,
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
    );
  }
}
