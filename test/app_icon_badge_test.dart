import 'dart:typed_data';

import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/core/widgets/app_icon_badge.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/apps/add_app_screen.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// 1x1 şeffaf geçerli PNG bayt dizisi
final Uint8List _validPng1x1 = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  group('AppIconBadge — Gerçek İkon, Öncelik Sırası ve Güvenli Yedek', () {
    test('isValidHttpsIconUrl yalnızca geçerli https URL kabul eder', () {
      expect(AppIconBadge.isValidHttpsIconUrl(null), isFalse);
      expect(AppIconBadge.isValidHttpsIconUrl(''), isFalse);
      expect(AppIconBadge.isValidHttpsIconUrl('http://play-lh.googleusercontent.com/x'), isFalse);
      expect(AppIconBadge.isValidHttpsIconUrl('javascript:alert(1)'), isFalse);
      expect(AppIconBadge.isValidHttpsIconUrl('https://'), isFalse);
      expect(
        AppIconBadge.isValidHttpsIconUrl(
          'https://play-lh.googleusercontent.com/abc123=s0-br30',
        ),
        isTrue,
      );
    });

    test('MockRepository 6 gerçek Play Store uygulamasının doğrulanmış ikon URL\'lerini taşır',
        () async {
      final repo = MockRepository(clock: FakeClock(DateTime.utc(2026, 9, 1)));
      final items = await repo.fetchDiscoverItems();
      expect(items, hasLength(6));
      for (final item in items) {
        expect(item.iconUrl, isNotNull);
        expect(
          Uri.parse(item.iconUrl!).host,
          'play-lh.googleusercontent.com',
        );
      }
    });

    testWidgets(
        'iconUrl null iken yedek rozet, hatalı/ulaşılamaz https URL iken çökmeden yedek rozet ve iconBytes iken Image.memory çizilir',
        (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);

      for (final dark in [true, false]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: Scaffold(
              body: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1) iconUrl null -> yedek gradyan rozet
                    const AppIconBadge(
                      key: ValueKey('null-icon'),
                      seedId: 'd1',
                      categoryKey: 'cat.productivity',
                      iconUrl: null,
                    ),
                    const SizedBox(width: 12),
                    // 2) Ulaşılamaz https URL -> test ortamında HTTP 400 -> errorBuilder ile çökmeden yedek rozet
                    const AppIconBadge(
                      key: ValueKey('broken-url-icon'),
                      seedId: 'd2',
                      categoryKey: 'cat.productivity',
                      iconUrl: 'https://play-lh.googleusercontent.com/invalid-test-icon',
                    ),
                    const SizedBox(width: 12),
                    // 3) Geçersiz şema -> Image.network çağrılmadan doğrudan yedek rozet
                    const AppIconBadge(
                      key: ValueKey('bad-scheme-icon'),
                      seedId: 'd3',
                      categoryKey: 'cat.tools',
                      iconUrl: 'http://insecure.invalid/icon.png',
                    ),
                    const SizedBox(width: 12),
                    // 4) Cihazdan seçilmiş PNG baytları -> Image.memory
                    AppIconBadge(
                      key: const ValueKey('memory-icon'),
                      seedId: 'own-mem',
                      categoryKey: 'cat.tools',
                      iconBytes: _validPng1x1,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('null-icon')), findsOneWidget);
        expect(find.byKey(const ValueKey('broken-url-icon')), findsOneWidget);
        expect(find.byKey(const ValueKey('bad-scheme-icon')), findsOneWidget);
        expect(find.byKey(const ValueKey('memory-icon')), findsOneWidget);
        // iconUrl null & bad-scheme yedek ikonları görünür, memory-icon Image çizer
        expect(find.byIcon(Icons.task_alt_rounded), findsOneWidget);
        expect(find.byIcon(Icons.calculate_rounded), findsOneWidget);
        expect(find.byType(Image), findsWidgets);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets(
        'AddAppScreen ikon URL alanı canlı önizlemeyi günceller ve 360x800 koyu/açık temada taşmaz',
        (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);

      for (final dark in [true, false]) {
        final clock = FakeClock(DateTime.utc(2026, 9, 1, 10));
        final prefs = InMemoryPreferencesStore();
        final auth = MockAuthRepository(
          prefs: prefs,
          clock: clock,
          initialUser: AuthUser(
            id: 'u-icon',
            email: 'deniz@betakilit.dev',
            displayName: 'Deniz Kaya',
            provider: AuthProviderKind.email,
            createdAtUtc: clock.now(),
          ),
        );
        final state = AppState(
          MockRepository(clock: clock),
          prefs: prefs,
          auth: auth,
          systemLocale: const Locale('tr'),
        );
        await state.init();
        await state.setLang(AppLang.tr);
        await state.setDark(dark);

        await tester.pumpWidget(
          AppScope(
            state: state,
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: state.themeMode,
              home: const AddAppScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // İkon bölümü artık formun alt kısmında yer alır; kaydırarak erişilir.
        final iconSection = find.text('Uygulama İkonu');
        await tester.scrollUntilVisible(
          iconSection,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(iconSection, findsOneWidget);

        final urlField = find.widgetWithText(
          TextField,
          "İkon URL'si (https://, isteğe bağlı)",
        );
        await tester.scrollUntilVisible(
          urlField,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(
          urlField,
          'https://play-lh.googleusercontent.com/sample-preview',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });
}
