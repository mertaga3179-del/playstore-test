import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/economy/app_economy.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/external_link_launcher.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/discover/discover_detail_screen.dart';
import 'package:betakilit/main.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<({AppState state, FakeClock clock, MockExternalLinkLauncher launcher})>
    _setupDiscover({
  AppLang lang = AppLang.tr,
  bool dark = true,
  AppLaunchStatus launchStatus = AppLaunchStatus.opened,
}) async {
  final clock = FakeClock(DateTime.utc(2026, 8, 1, 10, 0));
  final prefs = InMemoryPreferencesStore();
  final launcher = MockExternalLinkLauncher(launchStatus: launchStatus);
  final auth = MockAuthRepository(
    prefs: prefs,
    clock: clock,
    initialUser: AuthUser(
      id: 'u-disc',
      email: 'deniz@customdomain.org',
      displayName: 'Deniz Kaya',
      provider: AuthProviderKind.email,
      createdAtUtc: clock.now(),
    ),
  );
  final state = AppState(
    MockRepository(clock: clock),
    prefs: prefs,
    auth: auth,
    linkLauncher: launcher,
    systemLocale: Locale(lang.code),
  );
  await state.init();
  await state.setLang(lang);
  await state.setDark(dark);
  return (state: state, clock: clock, launcher: launcher);
}

void main() {
  group('Keşfet 3 adımlı hızlı akış iş kuralları', () {
    test('adım 1 ve 2 bitmeden adım 3 puan vermez', () async {
      final ctx = await _setupDiscover();
      final item = ctx.state.discoverItems.first;

      final r0 = await ctx.state.completeDiscoverItem(
        item: item,
        rating: 5,
        feedback: 'Uygulama çok akıcı çalışıyor.',
      );
      expect(r0, DiscoverClaimResult.stepsIncomplete);
      expect(ctx.state.wallet.available, 0);

      ctx.state.markDiscoverInstallDone(item.id);
      final r1 = await ctx.state.completeDiscoverItem(
        item: item,
        rating: 4,
        feedback: '',
      );
      expect(r1, DiscoverClaimResult.stepsIncomplete);
      expect(ctx.state.wallet.available, 0);
    });

    test('30 sn yaşam döngüsü ölçümü: <30 sn kısmi süre gösterir, >=30 sn tamamlar',
        () async {
      final ctx = await _setupDiscover();
      final item = ctx.state.discoverItems.first;

      ctx.state.markDiscoverInstallDone(item.id);
      expect(ctx.state.startDiscoverExplore(item.id), isTrue);

      ctx.clock.advance(const Duration(seconds: 12));
      final partial = ctx.state.resumeDiscoverExplore(item.id);
      expect(partial, 12);
      expect(ctx.state.progressForDiscover(item.id).exploreDone, isFalse);

      expect(ctx.state.startDiscoverExplore(item.id), isTrue);
      ctx.clock.advance(const Duration(seconds: 22));
      final total = ctx.state.resumeDiscoverExplore(item.id);
      expect(total, 34);
      expect(ctx.state.progressForDiscover(item.id).exploreDone, isTrue);

      final claimed = await ctx.state.completeDiscoverItem(
        item: item,
        rating: 5,
        feedback: '',
      );
      expect(claimed, DiscoverClaimResult.claimed);
      expect(ctx.state.wallet.available, AppEconomy.discoverRewardPoints);
      expect(ctx.state.discoverCompletedTodayCount, 1);

      final again = await ctx.state.completeDiscoverItem(
        item: item,
        rating: 5,
        feedback: '',
      );
      expect(again, DiscoverClaimResult.alreadyCompleted);
      expect(ctx.state.wallet.available, AppEconomy.discoverRewardPoints);
    });

    test('günlük 6 limit (maks 90 Puan) uygulanır ve ertesi gün sıfırlanır',
        () async {
      final ctx = await _setupDiscover();
      expect(ctx.state.discoverItems.length, 6);
      for (final d in ctx.state.discoverItems) {
        expect(d.hasExternalLink, isTrue);
        expect(d.packageId, isNotNull);
        expect(d.playStoreUrl, isNot(contains('com.example.')));
      }
      ctx.state.discoverItems.add(
        DiscoverItem(
          id: 'd-extra-7',
          name: 'Firefox',
          developer: 'Mozilla',
          categoryKey: 'cat.tools',
          description: const {'tr': 'Tarayıcı', 'en': 'Browser'},
          playStoreUrl:
              'https://play.google.com/store/apps/details?id=org.mozilla.firefox',
          remainingSlots: 4,
          totalSlots: 4,
        ),
      );

      for (var i = 0; i < AppEconomy.discoverDailyLimit; i++) {
        final item = ctx.state.discoverItems[i];
        ctx.state.markDiscoverInstallDone(item.id);
        ctx.state.startDiscoverExplore(item.id);
        ctx.clock.advance(const Duration(seconds: 31));
        ctx.state.resumeDiscoverExplore(item.id);
        final res = await ctx.state.completeDiscoverItem(
          item: item,
          rating: 4,
          feedback: '',
        );
        expect(res, DiscoverClaimResult.claimed);
      }

      expect(ctx.state.discoverCompletedTodayCount, AppEconomy.discoverDailyLimit);
      expect(ctx.state.isDiscoverDailyLimitReached, isTrue);
      expect(ctx.state.wallet.available, AppEconomy.discoverDailyMaxPoints);

      final seventh = ctx.state.discoverItems[AppEconomy.discoverDailyLimit];
      ctx.state.markDiscoverInstallDone(seventh.id);
      ctx.state.startDiscoverExplore(seventh.id);
      ctx.clock.advance(const Duration(seconds: 35));
      ctx.state.resumeDiscoverExplore(seventh.id);
      final blocked = await ctx.state.completeDiscoverItem(
        item: seventh,
        rating: 5,
        feedback: '',
      );
      expect(blocked, DiscoverClaimResult.dailyLimitReached);
      expect(ctx.state.wallet.available, AppEconomy.discoverDailyMaxPoints);

      ctx.clock.advance(const Duration(days: 1));
      expect(ctx.state.discoverCompletedTodayCount, 0);
      expect(ctx.state.isDiscoverDailyLimitReached, isFalse);
      final nextDay = await ctx.state.completeDiscoverItem(
        item: seventh,
        rating: 5,
        feedback: '',
      );
      expect(nextDay, DiscoverClaimResult.claimed);
      expect(
        ctx.state.wallet.available,
        AppEconomy.discoverDailyMaxPoints + AppEconomy.discoverRewardPoints,
      );
    });

    test(
        'bootstrapApp yerel mock modunda exploreClock için sabitlenmemiş SystemUtcClock kullanır',
        () async {
      final boot = await bootstrapApp(
        useSupabaseOverride: false,
        prefsOverride: InMemoryPreferencesStore(),
      );
      expect(boot.usingSupabase, isFalse);
      expect(boot.state.exploreClock, isA<SystemUtcClock>());
    });

    test(
        'paused -> resumed (ana ekrandan veya Play Store üzerinden geçişte) 12 sn + 20 sn = 32 sn biriktirir',
        () async {
      final ctx = await _setupDiscover();
      final item = ctx.state.discoverItems.first;
      ctx.state.markDiscoverInstallDone(item.id);

      ctx.state.pauseDiscoverExplore(item.id);
      ctx.clock.advance(const Duration(seconds: 12));
      expect(ctx.state.resumeDiscoverExplore(item.id), 12);
      expect(ctx.state.progressForDiscover(item.id).exploreDone, isFalse);

      ctx.state.pauseDiscoverExplore(item.id);
      ctx.clock.advance(const Duration(seconds: 20));
      expect(ctx.state.resumeDiscoverExplore(item.id), 32);
      expect(ctx.state.progressForDiscover(item.id).exploreDone, isTrue);
    });

    test(
        'openDiscoverApp notVisibleOrNotInstalled durumunda Play Store fallback açar ve durumu döndürür',
        () async {
      final ctx = await _setupDiscover(
        launchStatus: AppLaunchStatus.notVisibleOrNotInstalled,
      );
      final item = ctx.state.discoverItems.first;

      final status = await ctx.state.openDiscoverApp(item);
      expect(status, AppLaunchStatus.openedStore);
      expect(ctx.launcher.launchedPackages, contains(item.packageId));
      expect(ctx.launcher.openedUrls, contains(item.playStoreUrl));
    });
  });

  group('Keşfet 360x800 Koyu & Açık Tema Widget Testleri', () {
    Future<void> setPhoneViewport(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
    }

    testWidgets(
        'Keşfet listesi, sade DiscoverDetailScreen ve Test Ediliyor alt sayfası 360x800 koyu & açık temada taşmadan çizilir',
        (tester) async {
      await setPhoneViewport(tester);

      for (final dark in [true, false]) {
        final ctx = await _setupDiscover(lang: AppLang.tr, dark: dark);
        await tester.pumpWidget(
          BetaKilitApp(key: ValueKey('discover-$dark'), state: ctx.state),
        );
        await tester.pumpAndSettle();

        expect(find.text('0 Puan'), findsOneWidget);
        expect(find.text('Bugünkü Test Hedefin'), findsOneWidget);
        expect(
          find.text(
            'Bugün 0/${AppEconomy.discoverDailyLimit} tamamlandı · Tavan: ${AppEconomy.discoverDailyMaxPoints} Puan',
          ),
          findsOneWidget,
        );
        expect(find.textContaining(':  '), findsNothing);
        expect(find.text('Google Görevler'), findsOneWidget);
        expect(
          find.text('+${AppEconomy.discoverRewardPoints} Puan'),
          findsWidgets,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Google Görevler'));
        await tester.pumpAndSettle();

        expect(
          find.text('+${AppEconomy.discoverRewardPoints}'),
          findsOneWidget,
        );
        expect(
          find.text('Bugün 0/${AppEconomy.discoverDailyLimit}'),
          findsOneWidget,
        );
        expect(find.text('Şimdi Test Et'), findsOneWidget);
        expect(find.text('Uygulama Hakkında'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Şimdi Test Et'));
        await tester.pumpAndSettle();

        expect(find.text('Test Ediliyor'), findsOneWidget);
        expect(find.text('Uygulamayı yükle'), findsOneWidget);
        expect(find.text('En az 30 saniye kullan'), findsOneWidget);
        expect(find.text('Değerlendir ve puanı al'), findsOneWidget);
        expect(find.text("Play Store'da Aç"), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text("Play Store'da Aç"));
        await tester.pumpAndSettle();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        expect(find.text('• Devam Ediyor (1/3)'), findsOneWidget);
        expect(find.text('✓ Tamamlandı'), findsNothing);
        expect(find.text('Teste Devam Et'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
        'Test Ediliyor alt sayfası paused->resumed ile 12 sn + 20 sn = 32 sn biriktirir, erken dönüşte yönlendirme gösterir ve 3. adımı anında açar',
        (tester) async {
      await setPhoneViewport(tester);
      final ctx = await _setupDiscover(lang: AppLang.tr, dark: true);
      final item = ctx.state.discoverItems.first;

      await tester.pumpWidget(
        AppScope(
          state: ctx.state,
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: DiscoverDetailScreen(item: item),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Şimdi Test Et'));
      await tester.pumpAndSettle();
      expect(find.text('Test Ediliyor'), findsOneWidget);

      void simulateOutsideApp(Duration elapsed) {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        ctx.clock.advance(elapsed);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }

      // Adım 1: Play Store'da Aç -> geri dönüşle kurulum onaylanır
      await tester.tap(find.text("Play Store'da Aç"));
      await tester.pumpAndSettle();
      simulateOutsideApp(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(ctx.state.progressForDiscover(item.id).installDone, isTrue);

      // Adım 2: Uygulamayı Aç -> 12 sn dışarıda -> 12 sn kullanıldı · 18 sn kaldı
      await tester.tap(find.text('Uygulamayı Aç'));
      await tester.pumpAndSettle();
      expect(ctx.launcher.launchedPackages, contains('com.google.android.apps.tasks'));
      simulateOutsideApp(const Duration(seconds: 12));
      await tester.pumpAndSettle();

      expect(ctx.state.progressForDiscover(item.id).exploreDone, isFalse);
      expect(find.text('12 sn kullanıldı · 18 sn kaldı'), findsWidgets);
      expect(find.text('Ana özellikleri dene'), findsOneWidget);
      expect(find.text('Uygulamaya Dön'), findsOneWidget);

      // İkinci tur: +20 sn (toplam 32 sn) -> adım 2 anında tamamlanır ve adım 3 açılır
      await tester.tap(find.text('Uygulamaya Dön'));
      await tester.pumpAndSettle();
      simulateOutsideApp(const Duration(seconds: 20));
      await tester.pumpAndSettle();

      expect(ctx.state.progressForDiscover(item.id).exploreDone, isTrue);
      expect(find.text('Tamamlandı (32/30 sn)'), findsWidgets);

      // Adım 3: Uygulama içi yıldız / metin kutusu kaldırıldı;
      // Önce Play Store'da Değerlendir tıklanmadan Tamamla butonu pasif olmalı.
      expect(find.byType(TextField), findsNothing);
      final claimBtn = find.text(
        'Tamamla ve +${AppEconomy.discoverRewardPoints} Puan Al',
      );
      await tester.scrollUntilVisible(
        claimBtn,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        find.text("Tamamlamak için önce 'Play Store'da Değerlendir'e dokun."),
        findsOneWidget,
      );
      await tester.tap(claimBtn);
      await tester.pumpAndSettle();
      expect(ctx.state.wallet.available, 0);
      expect(ctx.state.progressForDiscover(item.id).completed, isFalse);

      // Play Store'da Değerlendir'e dokununca kilit açılır ve +15 Puan alınır.
      final rateBtn = find.text("Play Store'da Değerlendir");
      await tester.scrollUntilVisible(
        rateBtn,
        -200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(rateBtn);
      await tester.pumpAndSettle();
      expect(ctx.state.hasOpenedReview(item.id), isTrue);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        claimBtn,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(claimBtn);
      await tester.pumpAndSettle();

      expect(ctx.state.wallet.available, AppEconomy.discoverRewardPoints);
      expect(ctx.state.progressForDiscover(item.id).completed, isTrue);
      expect(find.text('Test Ediliyor'), findsNothing);
      expect(find.text('✓ Tamamlandı'), findsOneWidget);
      expect(
        find.text('Tamamlandı (+${AppEconomy.discoverRewardPoints} Puan Alındı)'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
