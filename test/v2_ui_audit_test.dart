import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/economy/app_economy.dart';
import 'package:betakilit/core/monetization/ad_service.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/profile/how_it_works_screen.dart';
import 'package:betakilit/features/report/qa_reports_screen.dart';
import 'package:betakilit/features/settings/settings_screen.dart';
import 'package:betakilit/main.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppState> _buildAuditState({
  required bool signedIn,
  AppLang lang = AppLang.tr,
  bool dark = true,
  String email = 'developer.account@customdomain.org',
}) async {
  final clock = FakeClock(DateTime.utc(2026, 7, 1, 9));
  final prefs = InMemoryPreferencesStore();
  final auth = MockAuthRepository(
    prefs: prefs,
    clock: clock,
    initialUser: signedIn
        ? AuthUser(
            id: 'u-audit',
            email: email,
            displayName: 'Audit Developer',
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
    systemLocale: Locale(lang.code),
  );
  await state.init();
  await state.setLang(lang);
  await state.setDark(dark);
  return state;
}

void _assertNoForbiddenTexts() {
  const forbidden = [
    'MockAuthRepository',
    'Aşama 2',
    'Phase 2',
    'example.com',
    'tester.google@local.mock',
    'Google QA Tester',
    '(BetaKilit QA)',
    'şeref',
    'dHash',
    'Hamming',
    'Onayla',
    'İtiraz Et',
    'Moons',
    'Nighthowl',
    'Pack',
    'Wolf',
    'Starter',
  ];
  for (final word in forbidden) {
    expect(
      find.textContaining(word),
      findsNothing,
      reason: 'Ekranda yasaklı veya teknik metin bulundu: "$word"',
    );
  }
}

void main() {
  Future<void> setPhoneViewport(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
  }

  group('Parça 9D UI Denetimi (360x800 Koyu & Açık Tema)', () {
    testWidgets(
        'AuthScreen, tüm 4 sekme, HowItWorksScreen, QaReportsScreen ve SettingsScreen taşmadan ve yasaklı metinsiz çizilir',
        (tester) async {
      await setPhoneViewport(tester);

      // 1) AuthScreen koyu ve açık tema kontrolü
      for (final dark in [true, false]) {
        final loggedOut = await _buildAuditState(signedIn: false, dark: dark);
        await tester.pumpWidget(BetaKilitApp(state: loggedOut));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        _assertNoForbiddenTexts();
      }

      // 2) Giriş sonrası 4 sekme (Keşfet, Gruplar, Uygulamalarım, Profil)
      for (final dark in [true, false]) {
        final state = await _buildAuditState(signedIn: true, dark: dark);
        await tester.pumpWidget(BetaKilitApp(state: state));
        await tester.pumpAndSettle();

        for (var tab = 0; tab < 4; tab++) {
          state.goTab(tab);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          _assertNoForbiddenTexts();
        }
      }

      // 3) Nasıl Çalışır, QA Raporları ve Ayarlar tek tek koyu/açık temada taşmasız çizilir
      for (final dark in [true, false]) {
        final state = await _buildAuditState(signedIn: true, dark: dark);
        for (final screen in const [
          HowItWorksScreen(),
          QaReportsScreen(),
          SettingsScreen(),
        ]) {
          await tester.pumpWidget(
            AppScope(
              state: state,
              child: MaterialApp(
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: state.themeMode,
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          _assertNoForbiddenTexts();
        }
      }
    });

    testWidgets(
        'Sağ üst altın Puan Rozeti HowItWorksScreen açar, EscrowEngine takvimini gösterir ve SSS akordeon çalışır',
        (tester) async {
      await setPhoneViewport(tester);
      final state = await _buildAuditState(signedIn: true, dark: true);
      await tester.pumpWidget(BetaKilitApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PointsPillBadge));
      await tester.pumpAndSettle();

      expect(find.text('12 Testçi × 14 Gün = Üretim Erişimi'), findsOneWidget);
      // Eski V1/V2 kademeli takvim artıkları tamamen temizlenmiş olmalı.
      expect(find.text('Kademeli Puan ve Kontrol Takvimi'), findsNothing);
      expect(find.text('%35'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('4 Aşama'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('1. Katılım'), findsOneWidget);
      expect(find.text('4. Tamamlama'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Güven Puanı Tablosu'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Güven Puanı Tablosu'), findsOneWidget);

      // SSS akordeonunu aç ve kapat
      final faqQ1 = find.text('Neden günlük puan limiti var?');
      await tester.scrollUntilVisible(
        faqQ1,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(faqQ1);
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'günde en fazla ${AppEconomy.discoverDailyLimit} uygulama (${AppEconomy.discoverDailyMaxPoints} Puan)',
        ),
        findsOneWidget,
      );

      await tester.tap(faqQ1);
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'günde en fazla ${AppEconomy.discoverDailyLimit} uygulama (${AppEconomy.discoverDailyMaxPoints} Puan)',
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'QaReportsScreen ayarlarla karışmaz ve Raporu Panoya Kopyala çalışır',
        (tester) async {
      await setPhoneViewport(tester);
      String? copiedClipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedClipboard = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      final state = await _buildAuditState(signedIn: true, dark: true);

      // Veri yokken sahte rapor göstermez; temiz boş durum gösterir.
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: state.themeMode,
            home: const QaReportsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Testçiler geri bildirim gönderdikçe gerçek veriler burada toplanır.',
        ),
        findsOneWidget,
      );

      // Gerçek uygulama eklendiğinde QA Raporu kopyalanabilir.
      final realListing = Listing(
        id: 'qa-real-1',
        name: 'Kendi Uygulamam',
        developer: 'Audit Developer',
        description: const {'tr': 'Açıklama', 'en': 'Description'},
        categoryKey: 'cat.tools',
        reward: AppEconomy.groupEntryTotalPoints,
        verificationMode: VerificationMode.screenshotOcr,
        filledSlots: 1,
        totalSlots: AppEconomy.groupTotalSeats,
        sizeMb: 11,
        groupUrl: 'https://groups.google.com/g/real',
        playUrl: 'https://play.google.com/store/apps/details?id=com.audit.real',
        isOwn: true,
        publishMode: ListingPublishMode.group,
      );
      await state.addMyListing(realListing);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: state.themeMode,
            home: QaReportsScreen(
              key: const ValueKey('qa-filled'),
              initialListingId: realListing.id,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('14. Gün QA Raporları'), findsOneWidget);
      expect(find.text('Çökme'), findsOneWidget);
      expect(find.text('Çökme / Donma'), findsNothing);
      expect(find.text('Hesabı Sil'), findsNothing);
      expect(find.text('Koyu tema'), findsNothing);
      _assertNoForbiddenTexts();

      await tester.tap(find.text('Raporu Panoya Kopyala'));
      await tester.pumpAndSettle();

      expect(copiedClipboard, isNotNull);
      expect(copiedClipboard, contains('Kapalı Beta Test Özeti'));
      expect(copiedClipboard, contains('Kendi Uygulamam'));
      expect(copiedClipboard, isNot(contains('G1, G4, G7, G11, G14')));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Profil ve SettingsScreen uzun e-postayı tek satırda sığdırır; Dil, Tema ve Hesabı Sil çalışır',
        (tester) async {
      await setPhoneViewport(tester);
      const longEmail =
          'very.long.developer.support.address@custom-organization-domain.org';
      final state = await _buildAuditState(
        signedIn: true,
        dark: true,
        email: longEmail,
      );

      // Profil'de uzun kullanıcı e-postası tek satır ve taşmasız
      await tester.pumpWidget(BetaKilitApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      final profileEmailWidget = tester.widget<Text>(find.text(longEmail));
      expect(profileEmailWidget.maxLines, 1);
      expect(profileEmailWidget.overflow, TextOverflow.ellipsis);
      // Profil ve Gruplar aynı Güven Puanı kaynağını (100 GP) gösterir; "Yeni" çelişkisi yok.
      expect(find.text('Güvenilir · 100 GP'), findsOneWidget);
      expect(find.text('100 GP'), findsOneWidget);
      expect(find.text('Yeni'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'SettingsScreen uzun destek e-postasını tek satırda sığdırır; Dil, Tema ve Hesabı Sil çalışır',
        (tester) async {
      await setPhoneViewport(tester);
      const longEmail =
          'very.long.developer.support.address@custom-organization-domain.org';
      final state = await _buildAuditState(
        signedIn: true,
        dark: true,
        email: longEmail,
      );

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: state.themeMode,
            home: const SettingsScreen(supportEmailOverride: longEmail),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Grup Hatırlatmaları'), findsOneWidget);
      expect(find.textContaining('Gün 4, 7, 11 ve 14'), findsNothing);

      // Tema ve Dil değişikliği (yukarıdaki alan görünürken)
      await tester.tap(find.text('Koyu tema'));
      await tester.pumpAndSettle();
      expect(state.themeMode, ThemeMode.light);

      // Destek e-postası 3 bildirim anahtarından sonra alt kısımda yer alır
      await tester.scrollUntilVisible(
        find.text(longEmail),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final supportText = tester.widget<Text>(find.text(longEmail));
      expect(supportText.maxLines, 1);
      expect(supportText.overflow, TextOverflow.ellipsis);
      expect(supportText.softWrap, isFalse);
      expect(tester.takeException(), isNull);

      // Dil değişikliği için tekrar yukarı çık
      await tester.scrollUntilVisible(
        find.text('English'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(state.lang, AppLang.en);

      // Hesabı Sil akışı
      await tester.scrollUntilVisible(
        find.text('Delete Account'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Delete Account'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Account'), findsOneWidget);
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'DELETE');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete Permanently'));
      await tester.pumpAndSettle();

      expect(state.isSignedIn, isFalse);
      expect(tester.takeException(), isNull);
    });

    test('6/10 Ekonomi: Grup 120 giriş, 80 iade (ekstra puan yok), +15 GP ve Keşfet/Grup yayın maliyeti',
        () async {
      final state = await _buildAuditState(signedIn: true, dark: true);
      final group = state.groups.firstWhere((g) => g.isOpen);
      final myApp = Listing(
        id: 'audit-group-app',
        name: 'Audit Kapalı Beta',
        developer: 'Audit Developer',
        description: const {'tr': 'Test', 'en': 'Test'},
        categoryKey: 'cat.tools',
        reward: AppEconomy.groupEntryTotalPoints,
        verificationMode: VerificationMode.screenshotOcr,
        filledSlots: 0,
        totalSlots: AppEconomy.groupTotalSeats,
        sizeMb: 12,
        groupUrl: 'https://groups.google.com/g/audit',
        playUrl: 'https://play.google.com/store/apps/details?id=com.audit.beta',
        isOwn: true,
        publishMode: ListingPublishMode.group,
      );
      await state.addMyListing(myApp);

      // Başlangıç bakiyesi 0 iken gruba katılamaz.
      expect(state.wallet.available, AppEconomy.startingPoints);
      expect(
        await state.joinGroupWithDeposit(group, myApp),
        GroupJoinResult.insufficientPoints,
      );

      // 120 puanlık bakiye biriktiğini simüle et (8 Keşfet testi = 120 Puan).
      state.discoverEarnedPoints = AppEconomy.groupEntryTotalPoints;
      state.wallet.available = AppEconomy.groupEntryTotalPoints;
      expect(state.wallet.available, AppEconomy.groupEntryTotalPoints);

      // Gruba katıl: 120 düşer (0 kullanılabilir), 80 teminat kilitlenir, 40 hizmet payı.
      expect(
        await state.joinGroupWithDeposit(group, myApp),
        GroupJoinResult.joined,
      );
      expect(state.wallet.available, 0);
      expect(state.wallet.locked, AppEconomy.groupRefundableDeposit);

      // 14 gün tamamlanınca: 80 teminat iade edilir (ekstra puan yok), +15 GP ve +10 güven artar.
      final trustBefore = state.wallet.trust;
      final repBefore = state.reputation;
      await state.completeGroupSession(group);
      expect(state.wallet.available, AppEconomy.groupRefundableDeposit);
      expect(state.wallet.locked, 0);
      expect(state.reputation, repBefore + AppEconomy.reputationFinishBonus);
      expect(
        state.wallet.trust,
        (trustBefore + AppEconomy.groupCompletionTrustBonus).clamp(0, 100),
      );

      // Yayında (Keşfet) 3 testçi = 75 Puan harcanır ve Keşfet listesine eklenir (kalan 5 Puan).
      final discoverBefore = state.discoverItems.length;
      final discoverApp = Listing(
        id: 'pub-discover-1',
        name: 'Hızlı Liste',
        developer: 'Audit Developer',
        description: const {'tr': 'Notlar', 'en': 'Notes'},
        categoryKey: 'cat.productivity',
        reward: AppEconomy.discoverRewardPoints,
        verificationMode: VerificationMode.screenshotOcr,
        filledSlots: 0,
        totalSlots: 3,
        sizeMb: 12,
        groupUrl: '',
        playUrl: 'https://play.google.com/store/apps/details?id=com.audit.list',
        isOwn: true,
        publishMode: ListingPublishMode.discover,
      );
      final ok = await state.publishApp(
        listing: discoverApp,
        costPoints: AppEconomy.discoverSlotCost * 3,
      );
      expect(ok, isTrue);
      expect(
        state.wallet.available,
        AppEconomy.groupRefundableDeposit - AppEconomy.discoverSlotCost * 3,
      );
      expect(state.discoverItems.length, discoverBefore + 1);

      // Yetersiz bakiye (kalan 5 < 25) ile yeni yayın reddedilir.
      final rejected = await state.publishApp(
        listing: discoverApp,
        costPoints: AppEconomy.discoverSlotCost,
      );
      expect(rejected, isFalse);
    });
  });
}
