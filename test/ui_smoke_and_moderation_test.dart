import 'package:betakilit/core/app_config.dart';
import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/economy/app_economy.dart';
import 'package:betakilit/core/monetization/ad_service.dart';
import 'package:betakilit/core/services/app_logger.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/apps/app_participants_screen.dart';
import 'package:betakilit/features/checkin/checkin_screen.dart';
import 'package:betakilit/features/verification/verification_screen.dart';
import 'package:betakilit/main.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppState> _makeState({
  required bool signedIn,
  AppLang? lang,
  Locale systemLocale = const Locale('tr'),
  bool dark = true,
}) async {
  final clock = FakeClock(DateTime.utc(2026, 6, 1, 9));
  final prefs = InMemoryPreferencesStore();
  final auth = MockAuthRepository(
    prefs: prefs,
    clock: clock,
    initialUser: signedIn
        ? AuthUser(
            id: 'u-smoke',
            email: 'smoke@alanadi.com',
            displayName: 'Smoke Tester',
            provider: AuthProviderKind.email,
            createdAtUtc: clock.now(),
          )
        : null,
  );
  final state = AppState(
    MockRepository(clock: clock),
    prefs: prefs,
    auth: auth,
    adService: const DisabledAdService(),
    systemLocale: systemLocale,
  );
  await state.init();
  if (lang != null) await state.setLang(lang);
  await state.setDark(dark);
  return state;
}

void main() {
  group('AppLogger maskeleme', () {
    tearDown(() => AppLogger.setTestSink(null));

    test('e-posta, Bearer/JWT token ve apikey ifadelerini gizler', () {
      final logs = <String>[];
      AppLogger.setTestSink(logs.add);

      const sampleJwt =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.abc123XYZ_sig';
      AppLogger.error(
        'Auth failed for user.test@example.com with Bearer $sampleJwt and apikey=sb_secret_1234567890abcdef1234567890',
        error: Exception('token=mySecretToken999'),
        stackTrace: StackTrace.current,
        releaseModeOverride: false,
      );

      expect(logs, hasLength(1));
      final line = logs.first;
      expect(line, isNot(contains('user.test@example.com')));
      expect(line, isNot(contains(sampleJwt)));
      expect(line, isNot(contains('sb_secret_1234567890abcdef1234567890')));
      expect(line, isNot(contains('mySecretToken999')));
      expect(line, contains('[REDACTED_EMAIL]'));
      expect(line, contains('[REDACTED_TOKEN]'));
      expect(line, contains('apikey=[REDACTED]'));
    });

    test('release modunda stack trace log çıktısına sızmaz', () {
      final logs = <String>[];
      AppLogger.setTestSink(logs.add);

      AppLogger.error(
        'Unexpected failure for dev@example.com',
        error: StateError('sensitive internal error'),
        stackTrace:
            StackTrace.fromString('#0 secretFunction (file:///secret.dart:42)'),
        releaseModeOverride: true,
      );

      expect(logs, hasLength(1));
      expect(logs.first, isNot(contains('secretFunction')));
      expect(logs.first, isNot(contains('sensitive internal error')));
      expect(logs.first, isNot(contains('dev@example.com')));
    });
  });

  group('UGC şikâyet (submitReport)', () {
    test('geçerli şikâyeti kaydeder, aynı hedefe mükerrer şikâyeti engeller',
        () async {
      final state = await _makeState(signedIn: true);
      final targetId = state.pool.first.id;

      final first = await state.submitContentReport(
        targetType: ReportTargetType.listing,
        targetId: targetId,
        reason: ReportReason.spam,
        details: 'Yanıltıcı açıklama.',
      );
      expect(first, ReportResult.submitted);
      expect(state.hasReported(ReportTargetType.listing, targetId), isTrue);

      final second = await state.submitContentReport(
        targetType: ReportTargetType.listing,
        targetId: targetId,
        reason: ReportReason.other,
      );
      expect(second, ReportResult.duplicate);
    });
  });

  group('Opsiyonel reklam kancası (DisabledAdService)', () {
    test('adsEnabled varsayılan false ve reklam elemanı gösterilmez', () async {
      expect(AppConfig.adsEnabled, isFalse);
      const ads = DisabledAdService();
      expect(ads.isEnabled, isFalse);
      expect(await ads.showRewardedAd(), isFalse);
    });
  });

  group('Sistem dili varsayılanı', () {
    test('elle dil kaydı yoksa sistem dili en -> İngilizce, tr -> Türkçe başlar',
        () async {
      final enState = await _makeState(
        signedIn: false,
        systemLocale: const Locale('en', 'US'),
      );
      expect(enState.langPreference, AppLangPreference.system);
      expect(enState.lang, AppLang.en);
      expect(enState.themeMode, ThemeMode.dark);

      final frState = await _makeState(
        signedIn: false,
        systemLocale: const Locale('fr', 'FR'),
      );
      expect(frState.lang, AppLang.en);

      final trState = await _makeState(
        signedIn: false,
        systemLocale: const Locale('tr', 'TR'),
      );
      expect(trState.langPreference, AppLangPreference.system);
      expect(trState.lang, AppLang.tr);
    });
  });

  group('Küçük ekran (360x800) UI smoke testleri', () {
    Future<void> setPhoneViewport(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
    }

    testWidgets(
        'Oturumsuzken Onboarding olmadan doğrudan AuthScreen açılır ve geliştirici notu içermez',
        (tester) async {
      await setPhoneViewport(tester);

      final trState = await _makeState(
        signedIn: false,
        systemLocale: const Locale('tr'),
        dark: true,
      );
      await tester.pumpWidget(BetaKilitApp(state: trState));
      await tester.pumpAndSettle();

      expect(find.text('BetaKilit'), findsOneWidget);
      expect(find.text('Giriş Yap'), findsWidgets);
      expect(find.textContaining('MockAuthRepository'), findsNothing);
      expect(find.textContaining('Aşama 2'), findsNothing);
      expect(find.textContaining('Phase 2'), findsNothing);
      expect(find.textContaining('example.com'), findsNothing);
      expect(find.text('TR'), findsNothing);
      expect(find.text('EN'), findsNothing);
      expect(tester.takeException(), isNull);

      final enState = await _makeState(
        signedIn: false,
        systemLocale: const Locale('en'),
        dark: false,
      );
      await tester.pumpWidget(BetaKilitApp(state: enState));
      await tester.pumpAndSettle();
      expect(find.text('Sign In'), findsWidgets);
      expect(find.textContaining('MockAuthRepository'), findsNothing);
      expect(find.textContaining('example.com'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        '4 sekmeli ana kabuk (Keşfet, Gruplar, Uygulamalarım, Profil) 360x800 koyu ve açık temada taşmadan çizilir',
        (tester) async {
      await setPhoneViewport(tester);

      for (final (lang, dark) in [
        (AppLang.tr, true),
        (AppLang.en, false),
      ]) {
        final state = await _makeState(
          signedIn: true,
          lang: lang,
          dark: dark,
        );
        await tester.pumpWidget(BetaKilitApp(state: state));
        await tester.pumpAndSettle();

        expect(
          find.text(lang == AppLang.tr ? 'Keşfet' : 'Discover'),
          findsWidgets,
        );
        expect(
          find.text(lang == AppLang.tr ? 'Gruplar' : 'Groups'),
          findsOneWidget,
        );
        expect(
          find.text(lang == AppLang.tr ? 'Uygulamalarım' : 'My Apps'),
          findsOneWidget,
        );
        expect(
          find.text(lang == AppLang.tr ? 'Profil' : 'Profile'),
          findsOneWidget,
        );

        for (var tab = 0; tab < 4; tab++) {
          state.goTab(tab);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('Reklam'), findsNothing);
          expect(find.textContaining('Watch Ad'), findsNothing);
          expect(find.textContaining('example.com'), findsNothing);
        }

        // Puan rozeti tıklandığında Nasıl Çalışır açılır, sonra geri dönülür.
        await tester.tap(find.byType(PointsPillBadge));
        await tester.pumpAndSettle();
        expect(
          find.text(lang == AppLang.tr ? 'Nasıl Çalışır' : 'How It Works'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
        'Keşfet teknik gürültü içermez, İlan Detayı açılır ve Verification/Checkin dHash/Hamming sızdırmaz',
        (tester) async {
      await setPhoneViewport(tester);

      final state = await _makeState(
        signedIn: true,
        lang: AppLang.tr,
        dark: true,
      );
      await tester.pumpWidget(BetaKilitApp(state: state));
      await tester.pumpAndSettle();

      // 1) Keşfet ekranında teknik çöp ve eski debug çubuğu görünmez.
      expect(find.text('Bugünkü Test Hedefin'), findsOneWidget);
      expect(
        find.text(
          'Bugün 0/${AppEconomy.discoverDailyLimit} tamamlandı · Tavan: ${AppEconomy.discoverDailyMaxPoints} Puan',
        ),
        findsOneWidget,
      );
      expect(find.text('Google Görevler'), findsOneWidget);
      expect(find.textContaining('OCR'), findsNothing);
      expect(find.textContaining('SDK kodu'), findsNothing);
      expect(find.textContaining('MB'), findsNothing);
      expect(find.textContaining('Simüle UTC'), findsNothing);
      expect(find.text('Kullanılabilir Puan'), findsNothing);
      expect(tester.takeException(), isNull);

      // 2) İlan kartına tıklayınca Keşfet detayı ve Test Ediliyor alt sayfası açılır.
      await tester.tap(find.text('Google Görevler'));
      await tester.pumpAndSettle();
      expect(find.text('Şimdi Test Et'), findsOneWidget);
      expect(find.textContaining('OCR'), findsNothing);
      expect(find.textContaining('MB'), findsNothing);
      await tester.tap(find.text('Şimdi Test Et'));
      await tester.pumpAndSettle();
      expect(find.text('Test Ediliyor'), findsOneWidget);
      expect(find.text("Play Store'da Aç"), findsOneWidget);
      expect(find.text('En az 30 saniye kullan'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 3) VerificationScreen ve CheckinScreen dHash / Hamming metni içermez.
      final listing = state.pool.first;
      await state.joinTest(listing);
      final activeTest = state.testFor(listing.id)!;

      await tester.pumpWidget(
        AppScopeWrapper(
          state: state,
          child: VerificationScreen(test: activeTest),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ekran Görüntüsü Seç ve Doğrula'), findsOneWidget);
      expect(find.textContaining('dHash'), findsNothing);
      expect(find.textContaining('Hamming'), findsNothing);
      expect(find.textContaining('Simüle UTC'), findsNothing);
      expect(tester.takeException(), isNull);

      // Gün 4 penceresine ilerle ve CheckinScreen kontrol et.
      await state.completeCheckpoint(
        activeTest,
        1,
        const CheckinEntry(day: 1, crash: CrashReport.none, feedback: ''),
      );
      await state.advanceClock(const Duration(days: 3));

      await tester.pumpWidget(
        AppScopeWrapper(
          state: state,
          child: CheckinScreen(test: activeTest, checkpoint: 4),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Kontrolü Gönder'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Kontrolü Gönder'), findsOneWidget);
      expect(find.textContaining('dHash'), findsNothing);
      expect(find.textContaining('Hamming'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Gruplar sekmesi 360x800 taşmadan çizilir, Açık Gruplar / Grubum ve 4 kural satırını gösterir',
        (tester) async {
      await setPhoneViewport(tester);

      final state = await _makeState(
        signedIn: true,
        lang: AppLang.tr,
        dark: true,
      );
      await tester.pumpWidget(BetaKilitApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Gruplar'));
      await tester.pumpAndSettle();

      expect(find.text('Açık Gruplar'), findsOneWidget);
      expect(find.text('Grubum'), findsOneWidget);
      expect(find.textContaining('Grup #01'), findsOneWidget);
      expect(find.text('Grubu İncele'), findsWidgets);
      expect(find.textContaining('Moons'), findsNothing);
      expect(find.textContaining('Wolf'), findsNothing);
      expect(find.textContaining('Pack'), findsNothing);
      expect(find.textContaining('Nighthowl'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.textContaining('Erken çıkış:'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('Giriş: ${AppEconomy.groupEntryTotalPoints} Puan'),
        findsWidgets,
      );
      expect(find.textContaining('İade: 14 gün'), findsOneWidget);
      expect(find.textContaining('Günlük eksik görev:'), findsOneWidget);
      expect(find.textContaining('Erken çıkış:'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Grubum sekmesi kendi doğru alt başlığını gösterir.
      await tester.scrollUntilVisible(
        find.text('Grubum'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Grubum'));
      await tester.pumpAndSettle();
      expect(find.text('Henüz katıldığın bir test grubu yok.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Uygulamalarım Play Console rehberi kalıcı kaydedilir ve Katılımcılar Onayla/İtiraz/teknik kod içermez',
        (tester) async {
      await setPhoneViewport(tester);

      final state = await _makeState(
        signedIn: true,
        lang: AppLang.tr,
        dark: true,
      );
      await tester.pumpWidget(BetaKilitApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Uygulamalarım'));
      await tester.pumpAndSettle();

      expect(find.text('Henüz uygulama eklemedin.'), findsOneWidget);
      expect(find.text('Yeni Uygulama Ekle'), findsOneWidget);
      expect(
        find.text('Play Console kurulumunu tamamla (0/4)'),
        findsOneWidget,
      );
      expect(find.text('Kurulum Rehberi'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Kurulum Rehberini açıp 4 adımı işaretle ve PreferencesStore kalıcılığını doğrula.
      await tester.tap(find.text('Kurulum Rehberi'));
      await tester.pumpAndSettle();

      for (final stepPrefix in [
        '1. Kapalı test',
        '2. Hedef ülke',
        '3. Test sürümünü',
        '4. Kapalı test katılım',
      ]) {
        final item = find.textContaining(stepPrefix);
        await tester.scrollUntilVisible(
          item,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(item);
        await tester.pumpAndSettle();
      }
      expect(
        await state.prefs.getString(PrefKeys.playConsoleGuideSteps),
        '0,1,2,3',
      );
      expect(tester.takeException(), isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Play Console hazır'), findsOneWidget);

      // Katılımcılar ekranını kontrol et: boş durumda "Henüz katılımcı yok.",
      // Onayla, İtiraz Et, T-9012, T-1189, dHash, Hamming yok.
      final myApp = Listing(
        id: 'smoke-own-1',
        name: 'Deneme Uygulamam',
        developer: 'Test Geliştirici',
        description: const {'tr': 'Test', 'en': 'Test'},
        categoryKey: 'cat.tools',
        reward: AppEconomy.groupEntryTotalPoints,
        verificationMode: VerificationMode.screenshotOcr,
        filledSlots: 0,
        totalSlots: AppEconomy.groupTotalSeats,
        sizeMb: 10,
        groupUrl: 'https://groups.google.com/g/smoke',
        playUrl: 'https://play.google.com/store/apps/details?id=com.smoke.app',
        isOwn: true,
        publishMode: ListingPublishMode.group,
      );
      await state.addMyListing(myApp);

      await tester.pumpWidget(
        AppScopeWrapper(
          state: state,
          child: AppParticipantsScreen(listing: myApp),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Henüz katılımcı yok.'), findsOneWidget);
      expect(
        find.text(
          'Doğrulamalar ve puan kararları otomatik sistem kurallarıyla yapılır.',
        ),
        findsOneWidget,
      );
      expect(find.text('Selin Aydın'), findsNothing);
      expect(find.text('Onayla'), findsNothing);
      expect(find.text('İtiraz Et'), findsNothing);
      expect(find.textContaining('T-9012'), findsNothing);
      expect(find.textContaining('T-1189'), findsNothing);
      expect(find.textContaining('dHash'), findsNothing);
      expect(find.textContaining('Hamming'), findsNothing);
      expect(tester.takeException(), isNull);

      // Gerçek katılımcı eklendiğinde Bildir aksiyonu hatasız açılır (Onayla/İtiraz yok).
      state.testers[myApp.id] = [
        Tester(
          id: 'real-tester-1',
          status: TesterStatus.active,
          completedDays: 2,
          feedbackNote: 'Giriş akışı sorunsuz çalışıyor.',
        ),
      ];
      await tester.pumpWidget(
        AppScopeWrapper(
          state: state,
          child: AppParticipantsScreen(
            key: const ValueKey('participants-with-real'),
            listing: myApp,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.flag_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('İçeriği Bildir'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class AppScopeWrapper extends StatelessWidget {
  const AppScopeWrapper({
    super.key,
    required this.state,
    required this.child,
  });

  final AppState state;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: state.themeMode,
        home: child,
      ),
    );
  }
}
