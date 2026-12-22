import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart'
    show FlutterError, PlatformDispatcher, TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_config.dart';
import 'core/app_scope.dart';
import 'core/app_state.dart';
import 'core/auth/auth_repository.dart';
import 'core/auth/supabase_auth_repository.dart';
import 'core/monetization/ad_service.dart';
import 'core/notifications/local_notification_scheduler.dart';
import 'core/notifications/notification_scheduler.dart';
import 'core/security/play_integrity_service.dart';
import 'core/services/app_logger.dart';
import 'core/services/clock.dart';
import 'core/services/preferences_store.dart';
import 'core/theme/app_theme.dart';
import 'core/verification/file_screenshot_metadata.dart';
import 'core/verification/mlkit_ocr_provider.dart';
import 'core/verification/ocr_provider.dart';
import 'data/mock_repository.dart';
import 'data/repository.dart';
import 'data/supabase_repository.dart';
import 'features/auth/auth_screen.dart';
import 'features/shell/home_shell.dart';

/// Çift modlu başlatma sonucu: testler ağ çağrısı olmadan mock modunu doğrulayabilir.
class AppBootstrapResult {
  const AppBootstrapResult({
    required this.state,
    required this.integrity,
    required this.adService,
    required this.usingSupabase,
  });

  final AppState state;
  final PlayIntegrityService integrity;
  final AdService adService;
  final bool usingSupabase;
}

/// Ortam değişkenlerine göre Supabase veya yerel Mock modunu seçer.
/// `isSupabaseConfigured == false` ise hiçbir ağ çağrısı yapılmaz.
/// [deferSecondaryInit] `true` olduğunda bildirim, zaman dilimi ve ağ kurulumu
/// ilk kare çizildikten sonra çalıştırılır (sıfır başlangıç takılması).
Future<AppBootstrapResult> bootstrapApp({
  bool? useSupabaseOverride,
  PreferencesStore? prefsOverride,
  Clock? clockOverride,
  bool? isProductionOverride,
  bool deferSecondaryInit = false,
}) async {
  var useSupabase = useSupabaseOverride ?? AppConfig.isSupabaseConfigured;
  final isProduction = isProductionOverride ?? AppConfig.isProductionMode();
  final prefs = prefsOverride ??
      await SharedPreferencesStore.create().timeout(
        const Duration(seconds: 2),
        onTimeout: () => InMemoryPreferencesStore(),
      );

  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final isMobile =
      isAndroid || (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  final OcrProvider ocrProvider =
      isAndroid ? MlKitOcrProvider() : MockOcrProvider();

  final PlayIntegrityService integrity = MockPlayIntegrityService(
    allowDevBypass: !isProduction && !AppConfig.playIntegrityEnabled,
    isProduction: isProduction,
  );
  const AdService adService = DisabledAdService();

  late final Clock clock;
  late final Repository repo;
  late final AuthRepository auth;

  if (useSupabase) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      ).timeout(const Duration(seconds: 5));
      final client = Supabase.instance.client;
      clock = clockOverride ?? const SystemUtcClock();
      repo = SupabaseRepository(client, clock: clock);
      auth = SupabaseAuthRepository(client, prefs: prefs);
    } catch (e, st) {
      AppLogger.error('Supabase.initialize failed', error: e, stackTrace: st);
      useSupabase = false;
      clock = clockOverride ?? FakeClock(const SystemUtcClock().now());
      repo = MockRepository(clock: clock);
      auth = MockAuthRepository(prefs: prefs, clock: clock);
    }
  } else {
    clock = clockOverride ?? FakeClock(const SystemUtcClock().now());
    repo = MockRepository(clock: clock);
    auth = MockAuthRepository(prefs: prefs, clock: clock);
  }

  final NotificationScheduler notifications = isMobile
      ? LocalNotificationScheduler(clock: clock)
      : MockNotificationScheduler(clock: clock);

  final state = AppState(
    repo,
    ocrProvider: ocrProvider,
    metadataReader: const FileScreenshotMetadataReader(),
    prefs: prefs,
    auth: auth,
    notifications: notifications,
    adService: adService,
  );
  await state.init(deferSecondary: deferSecondaryInit);
  return AppBootstrapResult(
    state: state,
    integrity: integrity,
    adService: adService,
    usingSupabase: useSupabase,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    AppLogger.error(
      'FlutterError: ${details.exceptionAsString()}',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.error(
      'Uncaught platform error',
      error: error,
      stackTrace: stack,
    );
    return true;
  };
  final boot = await bootstrapApp(deferSecondaryInit: true);
  runApp(BetaKilitApp(state: boot.state));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(boot.state.initSecondary());
  });
}

class BetaKilitApp extends StatelessWidget {
  const BetaKilitApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: Builder(
        builder: (context) {
          final app = context.app;
          final Widget home =
              app.isSignedIn ? const HomeShell() : const AuthScreen();
          return MaterialApp(
            title: AppConfig.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: app.themeMode,
            home: home,
          );
        },
      ),
    );
  }
}
