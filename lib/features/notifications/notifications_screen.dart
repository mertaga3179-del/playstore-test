import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../models/models.dart';

/// Uygulama içi bildirim kutusu: yana kaydırarak silme + Geri Al + Okundu Yap + Tümünü Sil.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Future<void> _deleteOne(
    BuildContext context,
    AppNotificationItem item,
  ) async {
    final app = context.app;
    final messenger = ScaffoldMessenger.of(context);
    final deletedMsg = context.t('notif.deleted');
    final undoLabel = context.t('notif.undo');

    HapticFeedback.lightImpact();
    final removed = await app.deleteNotification(item.id);
    if (removed == null || !context.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(deletedMsg),
          action: SnackBarAction(
            label: undoLabel,
            onPressed: () {
              app.restoreNotification(removed.item, removed.index);
            },
          ),
        ),
      );
  }

  Future<void> _clearAll(BuildContext context) async {
    final app = context.app;
    final messenger = ScaffoldMessenger.of(context);
    final clearedMsg = context.t('notif.clearedAll');
    final undoLabel = context.t('notif.undo');

    HapticFeedback.lightImpact();
    final snapshot = await app.clearAllNotifications();
    if (snapshot.isEmpty || !context.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(clearedMsg),
          action: SnackBarAction(
            label: undoLabel,
            onPressed: () {
              app.restoreAllNotifications(snapshot);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final items = app.inboxNotifications;
    final unread = app.unreadNotificationCount;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Text(
          context.t('notif.title'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (unread > 0)
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                app.markAllNotificationsRead();
              },
              child: Text(
                context.t('notif.markAllRead'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
            ),
          if (items.isNotEmpty)
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => _clearAll(context),
              child: Text(
                context.t('notif.clearAll'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.statusError,
                ),
              ),
            ),
          const SizedBox(width: 4),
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
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 32,
                        color: c.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.t('notif.emptyTitle'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.t('notif.emptySub'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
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
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return StaggeredEntrance(
                    index: index,
                    child: Dismissible(
                      key: ValueKey('notif-${item.id}'),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => _deleteOne(context, item),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          color: c.statusError,
                          borderRadius:
                              BorderRadius.circular(AppTheme.cardRadius),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      child: _NotificationCard(
                        item: item,
                        timeLabel:
                            _formatRelative(context, item.createdAt, app.now),
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          await app.markNotificationRead(item.id);
                          app.handleNotificationRoute(item.route);
                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                      ),
                    ),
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
    final (icon, chKey) = switch (item.channel) {
      NotificationChannel.group => (Icons.groups_outlined, 'notif.chGroup'),
      NotificationChannel.update => (
          Icons.system_update_outlined,
          'notif.chUpdate',
        ),
      NotificationChannel.campaign => (
          Icons.campaign_outlined,
          'notif.chCampaign',
        ),
    };

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: item.isRead ? c.borderSubtle : c.borderStrong,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              icon,
              size: 20,
              color: item.isRead ? c.textMuted : c.textPrimary,
            ),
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
                        color: item.isRead ? c.textSecondary : c.textPrimary,
                      ),
                    ),
                    Text(
                      '· $timeLabel',
                      style: TextStyle(fontSize: 11.5, color: c.textMuted),
                    ),
                    if (!item.isRead)
                      Container(
                        width: 6,
                        height: 6,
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
                    fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w700,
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
