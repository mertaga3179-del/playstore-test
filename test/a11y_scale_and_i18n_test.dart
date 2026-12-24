import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/economy/app_economy.dart';
import 'package:betakilit/core/monetization/ad_service.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/apps/add_app_screen.dart';
import 'package:betakilit/features/apps/app_participants_screen.dart';
import 'package:betakilit/features/apps/play_console_guide_screen.dart';
import 'package:betakilit/features/discover/discover_detail_screen.dart';
import 'package:betakilit/features/groups/group_detail_screen.dart';
import 'package:betakilit/features/groups/group_join_screen.dart';
import 'package:betakilit/features/groups/group_rules_sheet.dart';
import 'package:betakilit/features/profile/how_it_works_screen.dart';
import 'package:betakilit/features/report/qa_reports_screen.dart';
import 'package:betakilit/features/settings/settings_screen.dart';
import 'package:betakilit/main.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppState> _buildScaleState({
  required bool signedIn,
  required AppLang lang,
  bool dark = true,
}) async {
  final clock = FakeClock(DateTime.utc(2026, 9, 1, 10));
  final prefs = InMemoryPreferencesStore();
  final auth = MockAuthRepository(
    prefs: prefs,
    clock: clock,
    initialUser: signedIn
        ? AuthUser(
            id: 'u-a11y',
            email: 'deniz.kaya@betakilit.dev',
            displayName: 'Deniz Kaya',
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
  state.discoverEarnedPoints = 200;
  state.wallet.available = 200;
  return state;
}

Widget _scaledHost({
  required AppState state,
  required double scale,
  required Widget child,
}) {
  return AppScope(
    state: state,
    child: MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: state.themeMode,
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          padding: const EdgeInsets.only(top: 24, bottom: 24),
        ),
        child: inner!,
      ),
      home: child,
    ),
  );
}

void main() {
  Future<void> setPhoneViewport(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
  }

  group('Parça 10F — Büyük Yazı Ölçeği (1.3x ve 1.5x) & 360x800 Dayanıklılık', () {
    for (final scale in [1.3, 1.5]) {
      testWidgets(
          'Ana 4 sekme ve AuthScreen TextScaler($scale) ile 360x800 taşmadan çizilir (TR & EN)',
          (tester) async {
        await setPhoneViewport(tester);

        for (final lang in [AppLang.tr, AppLang.en]) {
          // 1) AuthScreen
          final loggedOut = await _buildScaleState(signedIn: false, lang: lang);
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 800),
                textScaler: TextScaler.linear(scale),
                padding: const EdgeInsets.only(top: 24, bottom: 24),
              ),
              child: BetaKilitApp(
                key: ValueKey('auth-$scale-${lang.code}'),
                state: loggedOut,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'AuthScreen overflow at scale=$scale lang=${lang.code}',
          );

          // 2) 4 sekme (Keşfet, Gruplar, Uygulamalarım, Profil)
          final signedIn = await _buildScaleState(signedIn: true, lang: lang);
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 800),
                textScaler: TextScaler.linear(scale),
                padding: const EdgeInsets.only(top: 24, bottom: 24),
              ),
              child: BetaKilitApp(
                key: ValueKey('home-$scale-${lang.code}'),
                state: signedIn,
              ),
            ),
          );
          await tester.pumpAndSettle();

          for (var tab = 0; tab < 4; tab++) {
            signedIn.goTab(tab);
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Tab $tab overflow at scale=$scale lang=${lang.code}',
            );
          }
        }
      });

      testWidgets(
          'Detay, alt sayfalar ve yardımcı ekranlar TextScaler($scale) ile 360x800 taşmadan çizilir',
          (tester) async {
        await setPhoneViewport(tester);
        final state = await _buildScaleState(signedIn: true, lang: AppLang.tr);
        final discoverItem = state.discoverItems.first;
        final openGroup = state.groups.firstWhere((g) => g.isOpen);
        final sampleListing = Listing(
          id: 'scale-own-1',
          name: 'Örnek Test Uygulaması',
          developer: 'Test Geliştirici',
          description: const {'tr': 'Açıklama', 'en': 'Description'},
          categoryKey: 'cat.tools',
          reward: AppEconomy.groupEntryTotalPoints,
          verificationMode: VerificationMode.screenshotOcr,
          filledSlots: 0,
          totalSlots: AppEconomy.groupTotalSeats,
          sizeMb: 10,
          groupUrl: 'https://groups.google.com/g/sample',
          playUrl: 'https://play.google.com/store/apps/details?id=com.sample.app',
          isOwn: true,
          publishMode: ListingPublishMode.group,
        );
        await state.addMyListing(sampleListing);

        final screens = <(String, Widget)>[
          ('DiscoverDetailScreen', DiscoverDetailScreen(item: discoverItem)),
          ('GroupDetailScreen', GroupDetailScreen(group: openGroup)),
          ('GroupRulesSheet', const Scaffold(body: GroupRulesSheet())),
          ('GroupJoinScreen', GroupJoinScreen(group: openGroup)),
          ('PlayConsoleGuideScreen', const PlayConsoleGuideScreen()),
          (
            'AppParticipantsScreen',
            AppParticipantsScreen(listing: sampleListing),
          ),
          ('AddAppScreen', const AddAppScreen()),
          ('HowItWorksScreen', const HowItWorksScreen()),
          ('QaReportsScreen', const QaReportsScreen()),
          ('SettingsScreen', const SettingsScreen()),
        ];

        for (final (name, screen) in screens) {
          await tester.pumpWidget(
            _scaledHost(
              state: state,
              scale: scale,
              child: KeyedSubtree(key: ValueKey('$name-$scale'), child: screen),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$name overflow at scale=$scale',
          );
        }

        // Test Ediliyor alt sayfası da TextScaler($scale) ile taşmaz.
        await tester.pumpWidget(
          _scaledHost(
            state: state,
            scale: scale,
            child: DiscoverDetailScreen(item: discoverItem),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Şimdi Test Et'));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Testing sheet overflow at scale=$scale',
        );
      });
    }

    testWidgets(
        'EN dilinde Türkçe metin, TR dilinde İngilizce ana etiket sızmaz ve ham hata metni yoktur',
        (tester) async {
      await setPhoneViewport(tester);

      // İngilizce modda tüm ana ekranlarda Türkçe sekme/etiket sızmaz
      final enState = await _buildScaleState(signedIn: true, lang: AppLang.en);
      await tester.pumpWidget(BetaKilitApp(state: enState));
      await tester.pumpAndSettle();

      for (var tab = 0; tab < 4; tab++) {
        enState.goTab(tab);
        await tester.pumpAndSettle();
        expect(find.text('Keşfet'), findsNothing);
        expect(find.text('Gruplar'), findsNothing);
        expect(find.text('Uygulamalarım'), findsNothing);
        expect(find.text('Profil'), findsNothing);
        expect(find.textContaining('Puan'), findsNothing);
        expect(find.textContaining('null'), findsNothing);
        expect(find.textContaining('Instance of'), findsNothing);
        expect(tester.takeException(), isNull);
      }

      // Türkçe modda ana ekranlarda İngilizce sekme/etiket sızmaz
      final trState = await _buildScaleState(signedIn: true, lang: AppLang.tr);
      await tester.pumpWidget(BetaKilitApp(state: trState));
      await tester.pumpAndSettle();

      for (var tab = 0; tab < 4; tab++) {
        trState.goTab(tab);
        await tester.pumpAndSettle();
        expect(find.text('Discover'), findsNothing);
        expect(find.text('Groups'), findsNothing);
        expect(find.text('My Apps'), findsNothing);
        expect(find.text('Profile'), findsNothing);
        expect(find.textContaining('Pts'), findsNothing);
        expect(find.textContaining('null'), findsNothing);
        expect(find.textContaining('Instance of'), findsNothing);
        expect(tester.takeException(), isNull);
      }

      // Ekonomi sabitleri tutarlı (6/10)
      expect(AppEconomy.discoverRewardPoints, 15);
      expect(AppEconomy.discoverDailyLimit, 6);
      expect(AppEconomy.groupEntryTotalPoints, 120);
    });
  });
}
