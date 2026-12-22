import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../models/models.dart';
import '../services/clock.dart';
import '../services/escrow_engine.dart';
import 'notification_scheduler.dart';

/// `flutter_local_notifications` tabanlı gerçek yerel bildirim adaptörü.
/// Kesin alarm izni (`USE_EXACT_ALARM` / `SCHEDULE_EXACT_ALARM`) KULLANMAZ;
/// esnek (`inexactAllowWhileIdle`) planlama yapar.
class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler({
    required this.clock,
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final Clock clock;
  final FlutterLocalNotificationsPlugin _plugin;
  final Map<String, List<int>> _sessionIds = {};
  bool _initialized = false;

  static const _channelId = 'betakilit_checkpoints';
  static const _channelName = 'QA Check Reminders';
  static const _channelDesc =
      'Closed beta checkpoint opening and closing reminders';

  @override
  bool get isReal => true;

  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> init() async {
    if (_initialized || !_isMobile) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: android,
          iOS: darwin,
        ),
      );
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_isMobile) return false;
    await init();
    if (!_initialized) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return (await android?.requestNotificationsPermission()) ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return (await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          )) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<ScheduledReminder>> scheduleForSession({
    required EscrowSession session,
    required String appName,
    required AppLang lang,
  }) async {
    await cancelForSession(session.id);
    final items = ReminderPlanBuilder.build(
      session: session,
      appName: appName,
      lang: lang,
      nowUtc: clock.now(),
    );
    if (!_isMobile) return items;
    await init();
    if (!_initialized) return items;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final ids = <int>[];
    for (final item in items) {
      try {
        final when = tz.TZDateTime.utc(
          item.scheduledAtUtc.year,
          item.scheduledAtUtc.month,
          item.scheduledAtUtc.day,
          item.scheduledAtUtc.hour,
          item.scheduledAtUtc.minute,
          item.scheduledAtUtc.second,
        );
        await _plugin.zonedSchedule(
          id: item.id,
          scheduledDate: when,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: item.title,
          body: item.body,
          payload: '${item.sessionId}:${item.checkpointDay}',
        );
        ids.add(item.id);
      } catch (_) {
        // İzin reddedildiyse veya platform kısıtladıysa uygulamayı çökertme.
      }
    }
    _sessionIds[session.id] = ids;
    return items;
  }

  @override
  Future<void> cancelForSession(String sessionId) async {
    final ids = _sessionIds.remove(sessionId) ?? _allPossibleIds(sessionId);
    if (!_isMobile || !_initialized) return;
    for (final id in ids) {
      try {
        await _plugin.cancel(id: id);
      } catch (_) {}
    }
  }

  @override
  Future<void> cancelAll() async {
    _sessionIds.clear();
    if (!_isMobile || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  List<int> _allPossibleIds(String sessionId) => [
        for (final day in ReminderPlanBuilder.reminderDays)
          for (final kind in ReminderKind.values)
            ReminderPlanBuilder.notificationId(sessionId, day, kind),
      ];
}
