import 'package:betakilit/core/reports/qa_report_builder.dart';
import 'package:betakilit/core/security/play_integrity_service.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/escrow_engine.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QaReportBuilder', () {
    const sample = QaReportData(
      appName: 'Bütçem',
      durationDays: 14,
      participantsCount: 18,
      completedCount: 15,
      completedChecks: 5,
      totalChecks: 5,
      verificationMode: VerificationMode.screenshotOcr,
      crashCount: 1,
      freezeCount: 2,
      notes: [
        QaFeedbackNote(
          day: 7,
          crash: CrashReport.crash,
          text: 'Grafik ekranını döndürünce uygulama kapandı.',
        ),
        QaFeedbackNote(
          day: 14,
          crash: CrashReport.none,
          text: 'Düzeltme sonrası tüm akışlar sorunsuz çalıştı.',
        ),
      ],
    );

    test('TR QA raporu doğru sayıları ve geri bildirimleri içerir', () {
      final out = QaReportBuilder.build(sample, AppLang.tr);
      expect(out, isNotEmpty);
      expect(out, contains('Kapalı Beta Test Özeti'));
      expect(out, contains('Bütçem'));
      expect(out, contains('18 katılımcı, 15 tamamlayan'));
      expect(out, contains('1 çökme, 2 donma'));
      expect(out, contains('Gün 7 [Çökme]'));
      expect(out, contains('Grafik ekranını döndürünce uygulama kapandı.'));
      expect(out, contains('Gün 14 [Sorun yok]'));
    });

    test('EN QA raporu doğru sayıları ve geri bildirimleri içerir', () {
      final out = QaReportBuilder.build(sample, AppLang.en);
      expect(out, isNotEmpty);
      expect(out, contains('Closed Beta Test Summary'));
      expect(out, contains('Bütçem'));
      expect(out, contains('18 participants, 15 completed'));
      expect(out, contains('1 crash, 2 freeze'));
      expect(out, contains('Day 7 [Crash]'));
      expect(out, contains('Day 14 [No issue]'));
      expect(out, contains('Düzeltme sonrası tüm akışlar sorunsuz çalıştı.'));
    });

    test('fromActiveTest gerçek oturumdan çökme/donma ve notları çıkarır', () {
      final clock = FakeClock(DateTime.utc(2026, 3, 1, 9));
      final engine = EscrowEngine(clock);
      final listing = Listing(
        id: 'l1',
        name: 'PDF Kutusu',
        developer: 'Sade Araçlar',
        description: const {'tr': 'PDF aracı', 'en': 'PDF tool'},
        categoryKey: 'cat.tools',
        reward: 100,
        verificationMode: VerificationMode.screenshotOcr,
        filledSlots: 16,
        totalSlots: 18,
        sizeMb: 9.8,
        groupUrl: 'https://groups.google.com/g/pdfkutusu-beta',
        playUrl: 'https://play.google.com/apps/testing/com.example.pdfkutusu',
      );
      final session = engine.join(id: listing.id, reward: listing.reward);
      final test = ActiveTest(listing: listing, session: session);
      test.done[7] = const CheckinEntry(
        day: 7,
        crash: CrashReport.freeze,
        feedback: 'Büyük PDF dosyası açılırken 3 saniye dondu.',
      );
      test.done[14] = const CheckinEntry(
        day: 14,
        crash: CrashReport.none,
        feedback: 'Son sürümde performans belirgin şekilde iyileşti.',
      );

      final data = QaReportBuilder.fromActiveTest(test, completedCount: 14);
      expect(data.participantsCount, 16);
      expect(data.completedCount, 14);
      expect(data.crashCount, 0);
      expect(data.freezeCount, 1);
      expect(data.notes.length, 2);

      final trReport = QaReportBuilder.build(data, AppLang.tr);
      expect(trReport, contains('PDF Kutusu'));
      expect(trReport, contains('16 katılımcı, 14 tamamlayan'));
      expect(trReport, contains('0 çökme, 1 donma'));
    });
  });

  group('MockPlayIntegrityService', () {
    test('üretim/release modunda bypass kesinlikle kapalıdır', () async {
      final prodService = MockPlayIntegrityService(
        allowDevBypass: true,
        isProduction: true,
      );
      expect(prodService.canBypass, isFalse);

      final verdict = await prodService.verifyDevice(nonce: 'nonce-abc-123');
      expect(verdict.meetsDeviceIntegrity, isFalse);
      expect(verdict.isBypassed, isFalse);
      expect(verdict.reasonCode, 'release_bypass_blocked');
    });

    test('yerel geliştirme modunda geçerli nonce ile bypass çalışır', () async {
      final devService = MockPlayIntegrityService(
        allowDevBypass: true,
        isProduction: false,
      );
      expect(devService.canBypass, isTrue);

      final ok = await devService.verifyDevice(nonce: 'dev-nonce-001');
      expect(ok.meetsDeviceIntegrity, isTrue);
      expect(ok.isBypassed, isTrue);
      expect(ok.deviceHash.length, 32);

      final badNonce = await devService.verifyDevice(nonce: '   ');
      expect(badNonce.meetsDeviceIntegrity, isFalse);
      expect(badNonce.reasonCode, 'invalid_nonce');
    });

    test('cihaz hash 1 cihaz = 1 aktif testçi için deterministiktir', () {
      final s = MockPlayIntegrityService(isProduction: false);
      final h1 = s.computeDeviceHash(
        installationId: 'inst-1',
        deviceFingerprint: 'pixel-9-abc',
      );
      final h2 = s.computeDeviceHash(
        installationId: 'inst-1',
        deviceFingerprint: 'pixel-9-abc',
      );
      final h3 = s.computeDeviceHash(
        installationId: 'inst-2',
        deviceFingerprint: 'pixel-9-abc',
      );
      expect(h1, h2);
      expect(h1, isNot(h3));
    });
  });
}
