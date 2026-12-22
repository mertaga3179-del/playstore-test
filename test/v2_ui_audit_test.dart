import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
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
    'dHash',
    'Hamming',
    'Onayla',
    'İtiraz Et',
    'Moons',
    'Nighthowl',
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
      await tester.scrollUntilVisible(
        find.text('Kademeli Puan ve Kontrol Takvimi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.scrollUntilVisible(
        find.text('%35'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      for (final cp in kCheckpoints) {
        final pctText = '%${kCheckpointPercent[cp]}';
        expect(find.text(pctText), findsWidgets);
      }

      // SSS akordeonunu aç ve kapat
      final faqQ1 = find.text('Neden 14 gün sürüyor?');
      await tester.scrollUntilVisible(
        faqQ1,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(faqQ1);
      await tester.pumpAndSettle();
      expect(find.textContaining('en az 12 test kullanıcısının'), findsOneWidget);

      await tester.tap(faqQ1);
      await tester.pumpAndSettle();
      expect(find.textContaining('en az 12 test kullanıcısının'), findsNothing);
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

      expect(find.text('14. Gün QA Raporları'), findsOneWidget);
      expect(find.text('Hesabı Sil'), findsNothing);
      expect(find.text('Koyu tema'), findsNothing);
      _assertNoForbiddenTexts();

      await tester.tap(find.text('Raporu Panoya Kopyala'));
      await tester.pumpAndSettle();

      expect(copiedClipboard, isNotNull);
      expect(copiedClipboard, contains('Kapalı Beta Test Özeti'));
      expect(copiedClipboard, contains('Not Defteri Lite'));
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

      final supportText = tester.widget<Text>(find.text(longEmail));
      expect(supportText.maxLines, 1);
      expect(supportText.overflow, TextOverflow.ellipsis);
      expect(supportText.softWrap, isFalse);
      expect(tester.takeException(), isNull);

      // Tema ve Dil değişikliği
      await tester.tap(find.text('Koyu tema'));
      await tester.pumpAndSettle();
      expect(state.themeMode, ThemeMode.light);

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(state.lang, AppLang.en);

      // Hesabı Sil akışı
      await tester.scrollUntilVisible(
        find.text('Delete Account'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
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
  });
}
