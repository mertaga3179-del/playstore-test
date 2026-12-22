import 'dart:ui';

import 'package:betakilit/core/app_config.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/monetization/ad_service.dart';
import 'package:betakilit/core/services/app_logger.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/main.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppState> _makeState({
  required bool onboardingSeen,
  required bool signedIn,
  AppLang lang = AppLang.tr,
  bool dark = false,
}) async {
  final clock = FakeClock(DateTime.utc(2026, 6, 1, 9));
  final prefs = InMemoryPreferencesStore();
  final auth = MockAuthRepository(
    prefs: prefs,
    clock: clock,
    initialUser: signedIn
        ? AuthUser(
            id: 'u-smoke',
            email: 'smoke@example.com',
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
  );
  await state.init();
  if (onboardingSeen) await state.completeOnboarding();
  await state.setLang(lang);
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
        stackTrace: StackTrace.fromString('#0 secretFunction (file:///secret.dart:42)'),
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
      final state = await _makeState(onboardingSeen: true, signedIn: true);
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

  group('Küçük ekran (360x800) UI smoke testleri', () {
    Future<void> setPhoneViewport(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
    }

    testWidgets('Onboarding TR/Açık ve EN/Koyu temada taşmadan çizilir',
        (tester) async {
      await setPhoneViewport(tester);

      final s1 = await _makeState(
          onboardingSeen: false, signedIn: false, lang: AppLang.tr, dark: false);
      await tester.pumpWidget(BetaKilitApp(state: s1));
      await tester.pumpAndSettle();
      expect(find.text('14 Günlük Kapalı Beta QA'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final s2 = await _makeState(
          onboardingSeen: false, signedIn: false, lang: AppLang.en, dark: true);
      await tester.pumpWidget(BetaKilitApp(state: s2));
      await tester.pumpAndSettle();
      expect(find.text('14-Day Closed Beta QA'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Auth ekranı 360x800 TR/EN ve Açık/Koyu temada taşmadan çizilir',
        (tester) async {
      await setPhoneViewport(tester);

      final s1 = await _makeState(
          onboardingSeen: true, signedIn: false, lang: AppLang.tr, dark: false);
      await tester.pumpWidget(BetaKilitApp(state: s1));
      await tester.pumpAndSettle();
      expect(find.text('Geliştirici QA Hesabı'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final s2 = await _makeState(
          onboardingSeen: true, signedIn: false, lang: AppLang.en, dark: true);
      await tester.pumpWidget(BetaKilitApp(state: s2));
      await tester.pumpAndSettle();
      expect(find.text('Developer QA Account'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Ana ekran kabuğu (4 sekme) 360x800 TR/EN ve Açık/Koyu temada taşmadan çizilir ve reklam elemanı içermez',
        (tester) async {
      await setPhoneViewport(tester);

      for (final (lang, dark) in [
        (AppLang.tr, false),
        (AppLang.en, true),
      ]) {
        final state = await _makeState(
          onboardingSeen: true,
          signedIn: true,
          lang: lang,
          dark: dark,
        );
        await tester.pumpWidget(BetaKilitApp(state: state));
        await tester.pumpAndSettle();

        for (var tab = 0; tab < 4; tab++) {
          state.goTab(tab);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('Reklam'), findsNothing);
          expect(find.textContaining('Watch Ad'), findsNothing);
        }
      }
    });
  });
}
