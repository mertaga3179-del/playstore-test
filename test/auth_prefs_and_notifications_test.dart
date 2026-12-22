import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/legal/legal_documents.dart';
import 'package:betakilit/core/notifications/notification_scheduler.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Locale, ThemeMode;

void main() {
  final t0 = DateTime.utc(2026, 4, 1, 9, 0);

  group('PreferencesStore kalıcılık', () {
    test('dil, tema, hatırlatma ve tanıtım tercihi yeniden başlatmada korunur',
        () async {
      final storage = <String, Object>{};
      final clock = FakeClock(t0);

      final app1 = AppState(
        MockRepository(clock: clock),
        prefs: InMemoryPreferencesStore(storage),
        auth: MockAuthRepository(
          prefs: InMemoryPreferencesStore(storage),
          clock: clock,
        ),
        notifications: MockNotificationScheduler(clock: clock),
        systemLocale: const Locale('tr'),
      );
      await app1.init();
      expect(app1.langPreference, AppLangPreference.system);
      expect(app1.lang, AppLang.tr);
      expect(app1.themeMode, ThemeMode.dark);
      expect(app1.onboardingSeen, isFalse);

      await app1.completeOnboarding();
      await app1.setLang(AppLang.en);
      await app1.setDark(false);
      await app1.setRemindersEnabled(false);
      await app1.signInWithGoogle();

      // Yeniden başlatma simülasyonu (aynı kalıcı depo üzerinde yeni AppState).
      final app2 = AppState(
        MockRepository(clock: clock),
        prefs: InMemoryPreferencesStore(storage),
        auth: MockAuthRepository(
          prefs: InMemoryPreferencesStore(storage),
          clock: clock,
        ),
        notifications: MockNotificationScheduler(clock: clock),
        systemLocale: const Locale('tr'),
      );
      await app2.init();

      expect(app2.onboardingSeen, isTrue);
      expect(app2.langPreference, AppLangPreference.en);
      expect(app2.lang, AppLang.en);
      expect(app2.themeMode, ThemeMode.light);
      expect(app2.remindersEnabled, isFalse);
      expect(app2.isSignedIn, isTrue);
      expect(app2.persistedSessionSummary, isNotNull);
    });
  });

  group('Auth ve Hesap Silme akışı', () {
    test('kayıt -> çıkış -> giriş -> hesap silme oturum, puan ve bildirimleri temizler',
        () async {
      final storage = <String, Object>{};
      final clock = FakeClock(t0);
      final prefs = InMemoryPreferencesStore(storage);
      final auth = MockAuthRepository(prefs: prefs, clock: clock);
      final notifications = MockNotificationScheduler(clock: clock);
      final app = AppState(
        MockRepository(clock: clock),
        prefs: prefs,
        auth: auth,
        notifications: notifications,
      );
      await app.init();

      // Kayıt
      final reg = await app.registerWithEmail(
        email: 'qa.dev@example.com',
        password: 'secret123',
        displayName: 'QA Dev',
      );
      expect(reg.success, isTrue);
      expect(app.currentUser?.email, 'qa.dev@example.com');

      // Çıkış ve tekrar giriş
      await app.signOut();
      expect(app.isSignedIn, isFalse);

      final wrong = await app.signInWithEmail(
        email: 'qa.dev@example.com',
        password: 'wrongpassword',
      );
      expect(wrong.success, isFalse);

      final ok = await app.signInWithEmail(
        email: 'qa.dev@example.com',
        password: 'secret123',
      );
      expect(ok.success, isTrue);

      // Teste katıl + Gün 1 tamamla (puan + bildirim oluşsun)
      final listing = app.pool.first;
      expect(await app.joinTest(listing), isTrue);
      final test = app.testFor(listing.id)!;
      expect(
        await app.completeCheckpoint(
          test,
          1,
          const CheckinEntry(day: 1, crash: CrashReport.none, feedback: ''),
        ),
        isTrue,
      );
      expect(app.wallet.available, greaterThan(0));
      expect(app.wallet.locked, greaterThan(0));
      expect(notifications.scheduled, isNotEmpty);

      // Hesabı Sil
      await app.deleteAccount();

      expect(app.isSignedIn, isFalse);
      expect(app.currentUser, isNull);
      expect(app.tests, isEmpty);
      expect(app.wallet.available, 0);
      expect(app.wallet.locked, 0);
      expect(app.persistedSessionSummary, isNull);
      expect(notifications.scheduled, isEmpty);
      expect(notifications.cancelAllCount, greaterThanOrEqualTo(1));
      expect(await auth.currentUser(), isNull);
    });
  });

  group('Kontrol Günü Bildirimleri', () {
    test('teste katılımda Gün 4, 7, 11, 14 açılış ve son 6 saat planlanır',
        () async {
      final clock = FakeClock(t0);
      final notifications = MockNotificationScheduler(clock: clock);
      final app = AppState(
        MockRepository(clock: clock),
        notifications: notifications,
      );
      await app.init();

      final listing = app.pool.first;
      expect(await app.joinTest(listing), isTrue);

      final planned = notifications.scheduledFor(listing.id);
      // 4 gün x 2 (pencere açılışı + kapanıştan 6 saat önce) = 8 hatırlatma.
      expect(planned.length, 8);
      expect(
        planned.map((r) => r.checkpointDay).toSet(),
        {4, 7, 11, 14},
      );
      expect(
        planned.where((r) => r.kind == ReminderKind.windowOpen).length,
        4,
      );
      expect(
        planned.where((r) => r.kind == ReminderKind.closingSoon).length,
        4,
      );
      expect(planned.every((r) => r.scheduledAtUtc.isUtc), isTrue);
    });

    test('tamamlama, forfeit ve hatırlatma anahtarı kapatmada bildirimler iptal olur',
        () async {
      final clock = FakeClock(t0);
      final notifications = MockNotificationScheduler(clock: clock);
      final app = AppState(
        MockRepository(clock: clock),
        notifications: notifications,
      );
      await app.init();

      // 1) Forfeit (erken ayrılma) -> o oturumun bildirimleri iptal olur
      final l1 = app.pool[0];
      await app.joinTest(l1);
      expect(notifications.scheduledFor(l1.id), isNotEmpty);
      await app.leaveTest(app.testFor(l1.id)!);
      expect(notifications.scheduledFor(l1.id), isEmpty);

      // 2) Hatırlatma anahtarını kapat -> tüm bildirimler iptal olur
      // Not: l1 erken ayrılma sonrası güven 68'e düştüğü için standart (<120 puan) ilan seçilir.
      final l2 = app.pool.firstWhere((l) => l.reward < 120 && l.hasFreeSlot && l.id != l1.id);
      expect(await app.joinTest(l2), isTrue);
      expect(notifications.scheduledFor(l2.id), isNotEmpty);
      await app.setRemindersEnabled(false);
      expect(notifications.scheduled, isEmpty);

      // Tekrar aç -> aktif test için yeniden planlanır
      await app.setRemindersEnabled(true);
      expect(notifications.scheduledFor(l2.id), isNotEmpty);

      // 3) 14. günü tamamla -> tamamlanan oturumun bildirimleri iptal olur
      final t2 = app.testFor(l2.id)!;
      await app.completeCheckpoint(
        t2,
        1,
        const CheckinEntry(day: 1, crash: CrashReport.none, feedback: ''),
      );
      for (final day in [4, 7, 11, 14]) {
        final opens = t2.session.opensAt(day);
        clock.set(opens.add(const Duration(hours: 1)));
        await app.advanceClock(Duration.zero);
        await app.completeCheckpoint(
          t2,
          day,
          CheckinEntry(
            day: day,
            crash: CrashReport.none,
            feedback: '14 günlük kapalı beta QA kontrolü sorunsuz geçti.',
          ),
        );
      }
      expect(t2.status, TestStatus.completed);
      expect(notifications.scheduledFor(l2.id), isEmpty);
    });
  });

  group('Yasal Metinler (TR / EN)', () {
    test('Gizlilik Politikası ve Kullanım Koşulları TR ve EN boş olmadan üretilir',
        () {
      for (final type in LegalDocType.values) {
        for (final lang in AppLang.values) {
          final doc = LegalDocumentBuilder.build(type, lang);
          expect(doc.title.trim(), isNotEmpty);
          expect(doc.sections, isNotEmpty);
          final plain = doc.toPlainText();
          expect(plain.length, greaterThan(200));
        }
      }

      final privacyTr =
          LegalDocumentBuilder.build(LegalDocType.privacyPolicy, AppLang.tr)
              .toPlainText();
      expect(privacyTr, contains('dHash'));
      expect(privacyTr, contains('48 saat'));
      expect(privacyTr, contains('Play Integrity'));

      final privacyEn =
          LegalDocumentBuilder.build(LegalDocType.privacyPolicy, AppLang.en)
              .toPlainText();
      expect(privacyEn, contains('dHash'));
      expect(privacyEn, contains('48 hours'));
      expect(privacyEn, contains('Play Integrity'));
    });
  });
}
