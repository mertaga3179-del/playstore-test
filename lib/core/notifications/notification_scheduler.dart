import '../../models/models.dart';
import '../services/clock.dart';
import '../services/escrow_engine.dart';

enum ReminderKind { windowOpen, closingSoon }

class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.sessionId,
    required this.appName,
    required this.checkpointDay,
    required this.kind,
    required this.scheduledAtUtc,
    required this.title,
    required this.body,
  });

  final int id;
  final String sessionId;
  final String appName;
  final int checkpointDay;
  final ReminderKind kind;
  final DateTime scheduledAtUtc;
  final String title;
  final String body;
}

/// Kontrol günleri için UTC [Clock] tabanlı bildirim planlama hesaplayıcısı.
/// Gün 4, 7, 11 ve 14 pencerelerinin açılışı ve kapanıştan 6 saat öncesi planlanır.
class ReminderPlanBuilder {
  ReminderPlanBuilder._();

  static const List<int> reminderDays = [4, 7, 11, 14];
  static const Duration closingWarningLead = Duration(hours: 6);

  /// Aynı oturum, gün ve tür için deterministik pozitif 31-bit bildirim kimliği.
  static int notificationId(String sessionId, int day, ReminderKind kind) {
    var h = 2166136261;
    for (final unit in sessionId.codeUnits) {
      h = ((h ^ unit) * 16777619) & 0x7fffffff;
    }
    return ((h % 1000000) * 100) + (day * 2) + kind.index;
  }

  static List<ScheduledReminder> build({
    required EscrowSession session,
    required String appName,
    required AppLang lang,
    required DateTime nowUtc,
  }) {
    if (session.isTerminal) return const [];
    final isTr = lang == AppLang.tr;
    final out = <ScheduledReminder>[];

    for (final day in reminderDays) {
      if (session.submissions.containsKey(day)) continue;

      final opens = session.opensAt(day).toUtc();
      if (opens.isAfter(nowUtc)) {
        out.add(ScheduledReminder(
          id: notificationId(session.id, day, ReminderKind.windowOpen),
          sessionId: session.id,
          appName: appName,
          checkpointDay: day,
          kind: ReminderKind.windowOpen,
          scheduledAtUtc: opens,
          title: isTr
              ? '$appName — Gün $day kontrolü açıldı'
              : '$appName — Day $day check is open',
          body: isTr
              ? '24 saatlik QA kontrol penceresi başladı. Kısa doğrulamanı tamamla.'
              : 'The 24-hour QA check window has opened. Complete your check.',
        ));
      }

      final closingSoon =
          session.closesAt(day).toUtc().subtract(closingWarningLead);
      if (closingSoon.isAfter(nowUtc)) {
        out.add(ScheduledReminder(
          id: notificationId(session.id, day, ReminderKind.closingSoon),
          sessionId: session.id,
          appName: appName,
          checkpointDay: day,
          kind: ReminderKind.closingSoon,
          scheduledAtUtc: closingSoon,
          title: isTr
              ? '$appName — Gün $day için son 6 saat'
              : '$appName — 6 hours left for Day $day',
          body: isTr
              ? 'Kontrol penceresi 6 saat içinde kapanacak.'
              : 'Your check window closes in 6 hours.',
        ));
      }
    }
    return out;
  }
}

/// Yerel bildirim planlayıcı soyutlaması.
/// Kesin alarm izni (`USE_EXACT_ALARM` / `SCHEDULE_EXACT_ALARM`) gerektirmez.
abstract class NotificationScheduler {
  bool get isReal;

  Future<void> init();

  /// Android 13+ bildirim iznini güvenli şekilde ister; reddedilirse çökmeden `false` döner.
  Future<bool> requestPermission();

  Future<List<ScheduledReminder>> scheduleForSession({
    required EscrowSession session,
    required String appName,
    required AppLang lang,
  });

  Future<void> cancelForSession(String sessionId);

  Future<void> cancelAll();
}

/// Birim testleri ve masaüstü/web ortamları için mock bildirim planlayıcı.
class MockNotificationScheduler implements NotificationScheduler {
  MockNotificationScheduler({
    required this.clock,
    this.grantPermission = true,
  });

  final Clock clock;
  bool grantPermission;

  final List<ScheduledReminder> _scheduled = [];
  final List<int> cancelledIds = [];
  int permissionRequests = 0;
  int cancelAllCount = 0;

  List<ScheduledReminder> get scheduled => List.unmodifiable(_scheduled);

  List<ScheduledReminder> scheduledFor(String sessionId) =>
      _scheduled.where((r) => r.sessionId == sessionId).toList();

  @override
  bool get isReal => false;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return grantPermission;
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
    _scheduled.addAll(items);
    return items;
  }

  @override
  Future<void> cancelForSession(String sessionId) async {
    final removed = _scheduled.where((r) => r.sessionId == sessionId).toList();
    for (final r in removed) {
      cancelledIds.add(r.id);
    }
    _scheduled.removeWhere((r) => r.sessionId == sessionId);
  }

  @override
  Future<void> cancelAll() async {
    for (final r in _scheduled) {
      cancelledIds.add(r.id);
    }
    _scheduled.clear();
    cancelAllCount++;
  }
}
