// Saf Dart 14. Gün QA Özet Rapor Üreticisi (TR / EN).
// Google Play Console üretim erişimi başvurusuna doğrudan yapıştırılabilir.
import '../../models/models.dart';
import '../app_config.dart';

class QaFeedbackNote {
  const QaFeedbackNote({
    required this.day,
    required this.crash,
    required this.text,
  });

  final int day;
  final CrashReport crash;
  final String text;
}

class QaReportData {
  const QaReportData({
    required this.appName,
    required this.durationDays,
    required this.participantsCount,
    required this.completedCount,
    required this.completedChecks,
    required this.totalChecks,
    required this.verificationMode,
    required this.crashCount,
    required this.freezeCount,
    required this.notes,
  });

  final String appName;
  final int durationDays;
  final int participantsCount;
  final int completedCount;
  final int completedChecks;
  final int totalChecks;
  final VerificationMode verificationMode;
  final int crashCount;
  final int freezeCount;
  final List<QaFeedbackNote> notes;
}

class QaReportBuilder {
  QaReportBuilder._();

  /// Tek bir tamamlanmış [ActiveTest] oturumundan [QaReportData] üretir.
  static QaReportData fromActiveTest(
    ActiveTest test, {
    int? participantsCount,
    int? completedCount,
  }) {
    final crashes =
        test.done.values.where((e) => e.crash == CrashReport.crash).length;
    final freezes =
        test.done.values.where((e) => e.crash == CrashReport.freeze).length;
    final notes = <QaFeedbackNote>[
      for (final cp in kCheckpoints)
        if (test.done[cp] != null && test.done[cp]!.feedback.trim().isNotEmpty)
          QaFeedbackNote(
            day: cp,
            crash: test.done[cp]!.crash,
            text: test.done[cp]!.feedback.trim(),
          ),
    ];

    return QaReportData(
      appName: test.listing.name,
      durationDays: 14,
      participantsCount: participantsCount ?? test.listing.filledSlots,
      completedCount: completedCount ??
          (test.status == TestStatus.completed ? 1 : 0),
      completedChecks: test.done.length,
      totalChecks: kCheckpoints.length,
      verificationMode: test.listing.verificationMode,
      crashCount: crashes,
      freezeCount: freezes,
      notes: notes,
    );
  }

  /// Play Console üretim erişimi formuna yapıştırılabilecek temiz TR veya EN özet üretir.
  static String build(QaReportData data, AppLang lang) {
    final isTr = lang == AppLang.tr;
    final modeText = switch (data.verificationMode) {
      VerificationMode.screenshotOcr => isTr
          ? 'Otomatik Ekran Doğrulaması'
          : 'Automated Screen Verification',
      VerificationMode.sdkCode =>
        isTr ? 'Uygulama İçi Doğrulama' : 'In-App Verification',
    };

    String crashLabel(CrashReport c) => switch (c) {
          CrashReport.none => isTr ? 'Sorun yok' : 'No issue',
          CrashReport.crash => isTr ? 'Çökme' : 'Crash',
          CrashReport.freeze => isTr ? 'Donma' : 'Freeze',
        };

    final b = StringBuffer();
    if (isTr) {
      b.writeln('Google Play Console — Kapalı Beta Test Özeti');
      b.writeln('Uygulama: ${data.appName} (${AppConfig.appName} QA)');
      b.writeln('Test Süresi: ${data.durationDays} gün');
      b.writeln(
          'Katılımcı / Tamamlayan: ${data.participantsCount} katılımcı, ${data.completedCount} tamamlayan');
      b.writeln(
          'Kontrol Noktaları: G1, G4, G7, G11, G14 (${data.completedChecks}/${data.totalChecks})');
      b.writeln('Doğrulama Yöntemi: $modeText');
      b.writeln(
          'Kararlılık Özeti: ${data.crashCount} çökme, ${data.freezeCount} donma bildirimi');
      b.writeln('Öne Çıkan Kullanıcı Geri Bildirimleri:');
      if (data.notes.isEmpty) {
        b.writeln('- Yazılı geri bildirim kaydı bulunmuyor.');
      } else {
        for (final n in data.notes) {
          b.writeln('- Gün ${n.day} [${crashLabel(n.crash)}]: ${n.text}');
        }
      }
    } else {
      b.writeln('Google Play Console — Closed Beta Test Summary');
      b.writeln('App: ${data.appName} (${AppConfig.appName} QA)');
      b.writeln('Test Duration: ${data.durationDays} days');
      b.writeln(
          'Participants / Completed: ${data.participantsCount} participants, ${data.completedCount} completed');
      b.writeln(
          'Checkpoints: D1, D4, D7, D11, D14 (${data.completedChecks}/${data.totalChecks})');
      b.writeln('Verification Method: $modeText');
      b.writeln(
          'Stability Summary: ${data.crashCount} crash, ${data.freezeCount} freeze report(s)');
      b.writeln('Highlighted Tester Feedback:');
      if (data.notes.isEmpty) {
        b.writeln('- No written feedback recorded.');
      } else {
        for (final n in data.notes) {
          b.writeln('- Day ${n.day} [${crashLabel(n.crash)}]: ${n.text}');
        }
      }
    }
    return b.toString().trimRight();
  }
}
