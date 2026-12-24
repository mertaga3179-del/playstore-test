import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/notifications/push_notification_service.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/services/version_checker.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/notifications/force_update_screen.dart';
import 'package:betakilit/features/notifications/notifications_screen.dart';
import 'package:betakilit/features/settings/settings_screen.dart';
import 'package:betakilit/features/shell/home_shell.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppState> _buildState({
  AppVersionConfig? versionConfig,
  MockPushNotificationService? pushService,
  ThemeMode theme = ThemeMode.dark,
}) async {
  final clock = FakeClock(DateTime.utc(2026, 6, 1, 10, 0));
  final repo = MockRepository(clock: clock, versionConfig: versionConfig);
  final prefs = InMemoryPreferencesStore({
    PrefKeys.onboardingSeen: true,
    PrefKeys.theme: theme == ThemeMode.dark ? 'dark' : 'light',
    PrefKeys.lang: 'tr',
  });
  final state = AppState(
    repo,
    prefs: prefs,
    pushService: pushService ?? MockPushNotificationService(),
  );
  await state.init();
  await state.signInWithGoogle();
  return state;
}

Widget _wrap(AppState state, Widget child, {double textScale = 1.0}) {
  return AppScope(
    state: state,
    child: AnimatedBuilder(
      animation: state,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: state.themeMode,
        builder: (ctx, c) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: c!,
        ),
        home: child,
      ),
    ),
  );
}

void main() {
  group('SemVer Sürüm Kontrolü', () {
    test('compareSemVer ve evaluateAppVersion doğru durumları döner', () {
      expect(compareSemVer('0.1.0', '0.1.0'), 0);
      expect(compareSemVer('0.1.0', '0.2.0'), -1);
      expect(compareSemVer('1.0.0', '0.9.9'), 1);
      expect(compareSemVer('0.1.0+1', '0.1.0'), 0);

      expect(
        evaluateAppVersion(
          currentVersion: '0.1.0',
          config: const AppVersionConfig(
            latestVersion: '0.1.0',
            minSupportedVersion: '0.1.0',
          ),
        ),
        AppVersionStatus.upToDate,
      );

      expect(
        evaluateAppVersion(
          currentVersion: '0.1.0',
          config: const AppVersionConfig(
            latestVersion: '0.2.0',
            minSupportedVersion: '0.1.0',
          ),
        ),
        AppVersionStatus.optionalUpdate,
      );

      expect(
        evaluateAppVersion(
          currentVersion: '0.1.0',
          config: const AppVersionConfig(
            latestVersion: '0.3.0',
            minSupportedVersion: '0.2.0',
          ),
        ),
        AppVersionStatus.forceUpdate,
      );
    });
  });

  group('Bildirim Kutusu, Kanal Tercihleri ve Yönlendirme', () {
    test('Demo bildirimleri yüklenir, okundu işaretleme ve topic senkronizasyonu çalışır',
        () async {
      final push = MockPushNotificationService();
      final state = await _buildState(pushService: push);

      expect(state.inboxNotifications.length, 3);
      expect(state.unreadNotificationCount, 2);
      expect(
        push.subscribedTopics,
        containsAll([
          PushChannelIds.group,
          PushChannelIds.update,
          PushChannelIds.campaign,
        ]),
      );

      await state.markNotificationRead(state.inboxNotifications.first.id);
      expect(state.unreadNotificationCount, 1);

      await state.markAllNotificationsRead();
      expect(state.unreadNotificationCount, 0);

      await state.updateNotificationPreferences(campaigns: false);
      expect(state.notificationPrefs.campaigns, isFalse);
      expect(push.subscribedTopics.contains(PushChannelIds.campaign), isFalse);
      expect(
        await state.prefs.getBool(PrefKeys.prefCampaigns),
        isFalse,
      );

      state.handleNotificationRoute('groups');
      expect(state.tab, 1);
      state.handleNotificationRoute('my_apps');
      expect(state.tab, 2);
    });
  });

  group('360x800 Koyu/Açık Tema Widget Testleri', () {
    for (final mode in [ThemeMode.dark, ThemeMode.light]) {
      testWidgets('NotificationsScreen 360x800 (${mode.name}, 1.3x) taşmadan açılır',
          (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final state = await _buildState(theme: mode);
        await tester.pumpWidget(
          _wrap(state, const NotificationsScreen(), textScale: 1.3),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bildirimler'), findsOneWidget);
        expect(find.text('Örnek Demo Verisi'), findsOneWidget);
        expect(find.text('Tümünü Okundu Yap'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Tümünü Okundu Yap'));
        await tester.pumpAndSettle();
        expect(state.unreadNotificationCount, 0);
      });
    }

    testWidgets('HomeShell zil rozeti ve isteğe bağlı güncelleme şeridi çalışır',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = await _buildState(
        versionConfig: const AppVersionConfig(
          latestVersion: '0.2.0',
          minSupportedVersion: '0.1.0',
        ),
      );
      await tester.pumpWidget(_wrap(state, const HomeShell()));
      await tester.pumpAndSettle();

      // Okunmamış 2 bildirim rozeti + isteğe bağlı güncelleme şeridi görünür
      expect(find.text('2'), findsOneWidget);
      expect(find.textContaining('0.2.0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ForceUpdateScreen 360x800 (1.3x) zorunlu güncelleme gösterir',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = await _buildState(
        versionConfig: const AppVersionConfig(
          latestVersion: '1.0.0',
          minSupportedVersion: '0.5.0',
          releaseNotes: 'Güvenlik ve bildirim iyileştirmeleri.',
        ),
      );
      await tester.pumpWidget(_wrap(state, const HomeShell(), textScale: 1.3));
      await tester.pumpAndSettle();

      expect(find.byType(ForceUpdateScreen), findsOneWidget);
      expect(find.text('Güncelleme Gerekli'), findsOneWidget);
      expect(find.text('Şimdi Güncelle'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SettingsScreen 3 bildirim kanal anahtarını gösterir',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = await _buildState();
      await tester.pumpWidget(_wrap(state, const SettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Grup Hatırlatmaları'), findsOneWidget);
      expect(find.text('Sürüm Güncellemeleri'), findsOneWidget);
      expect(find.text('Kampanya ve Bonuslar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
