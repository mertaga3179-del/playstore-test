import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/economy/app_economy.dart';
import 'package:betakilit/core/monetization/ad_service.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/groups/group_detail_screen.dart';
import 'package:betakilit/features/groups/group_join_screen.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppState> _makeState({
  bool dark = true,
  AppLang lang = AppLang.tr,
  int availablePoints = 0,
  int reputation = AppEconomy.startingReputation,
}) async {
  final clock = FakeClock(DateTime.utc(2026, 8, 1, 10));
  final prefs = InMemoryPreferencesStore();
  final auth = MockAuthRepository(
    prefs: prefs,
    clock: clock,
    initialUser: AuthUser(
      id: 'u-group-test',
      email: 'deniz.kaya@betakilit.dev',
      displayName: 'Deniz Kaya',
      provider: AuthProviderKind.email,
      createdAtUtc: clock.now(),
    ),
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
  state.discoverEarnedPoints = availablePoints;
  state.wallet.available = availablePoints;
  state.wallet.reputation = reputation;
  return state;
}

void _assertNoForbiddenWords() {
  const forbidden = [
    'Pack',
    'Wolf',
    'Wolves',
    'Moons',
    'Snarl',
    'Hunt',
    'Victory Howl',
    'Kurdun Yemini',
    'dHash',
    'Hamming',
    'Onayla',
    'İtiraz Et',
  ];
  for (final w in forbidden) {
    expect(
      find.textContaining(w),
      findsNothing,
      reason: 'Ekranda yasaklı metin bulundu: "$w"',
    );
  }
}

Widget _wrap(AppState state, Widget child) {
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

void main() {
  Future<void> setPhoneViewport(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
  }

  group('AppEconomy — Güven Puanı (GP) ve Gelişmiş Grup Kuralları', () {
    test('6 Güven Puanı kademesi doğru giriş, iade, hizmet ve erişim verir', () {
      final master = AppEconomy.entryTermsForReputation(200);
      expect(master.tier, GroupTier.master);
      expect(master.entryPoints, 60);
      expect(master.refundPoints, 40);
      expect(master.feePoints, 20);
      expect(master.canJoin, isTrue);

      final verified = AppEconomy.entryTermsForReputation(150);
      expect(verified.tier, GroupTier.verified);
      expect(verified.entryPoints, 90);
      expect(verified.refundPoints, 60);
      expect(verified.feePoints, 30);
      expect(verified.canJoin, isTrue);
      expect(AppEconomy.entryTermsForReputation(199).tier, GroupTier.verified);

      final reliable = AppEconomy.entryTermsForReputation(100);
      expect(reliable.tier, GroupTier.reliable);
      expect(reliable.entryPoints, 120);
      expect(reliable.refundPoints, 80);
      expect(reliable.feePoints, 40);
      expect(reliable.canJoin, isTrue);
      expect(AppEconomy.entryTermsForReputation(80).tier, GroupTier.reliable);
      expect(AppEconomy.entryTermsForReputation(149).tier, GroupTier.reliable);

      final risky = AppEconomy.entryTermsForReputation(79);
      expect(risky.tier, GroupTier.risky);
      expect(risky.entryPoints, 240);
      expect(risky.refundPoints, 120);
      expect(risky.feePoints, 120);
      expect(risky.canJoin, isTrue);
      expect(AppEconomy.entryTermsForReputation(60).tier, GroupTier.risky);

      final probation = AppEconomy.entryTermsForReputation(20);
      expect(probation.tier, GroupTier.probation);
      expect(probation.entryPoints, 380);
      expect(probation.refundPoints, 160);
      expect(probation.feePoints, 220);
      expect(probation.canJoin, isTrue);
      expect(AppEconomy.entryTermsForReputation(59).tier, GroupTier.probation);

      final restricted = AppEconomy.entryTermsForReputation(19);
      expect(restricted.tier, GroupTier.restricted);
      expect(restricted.canJoin, isFalse);
      expect(AppEconomy.entryTermsForReputation(0).canJoin, isFalse);
      expect(AppEconomy.entryTermsForReputation(-5).canJoin, isFalse);
    });

    test('Günlük %70 ihtar hesabı ve 3 ihtar gruptan atılma kuralı', () {
      expect(
        AppEconomy.isDailyCompletionInsufficient(
          completedApps: 6,
          totalApps: 10,
        ),
        isTrue,
      );
      expect(
        AppEconomy.isDailyCompletionInsufficient(
          completedApps: 7,
          totalApps: 10,
        ),
        isFalse,
      );
      expect(
        AppEconomy.isDailyCompletionInsufficient(
          completedApps: 10,
          totalApps: 15,
        ),
        isTrue,
      );
      expect(
        AppEconomy.isDailyCompletionInsufficient(
          completedApps: 11,
          totalApps: 15,
        ),
        isFalse,
      );

      var strikes = 0;
      strikes = AppEconomy.evaluateDailyStrikes(
        currentStrikes: strikes,
        completedApps: 5,
        totalApps: 15,
      );
      expect(strikes, 1);
      expect(AppEconomy.shouldKickForStrikes(strikes), isFalse);

      strikes = AppEconomy.evaluateDailyStrikes(
        currentStrikes: strikes,
        completedApps: 12,
        totalApps: 15,
      );
      expect(strikes, 1);

      strikes = AppEconomy.evaluateDailyStrikes(
        currentStrikes: strikes,
        completedApps: 0,
        totalApps: 15,
      );
      expect(strikes, 2);
      expect(AppEconomy.shouldKickForStrikes(strikes), isFalse);

      strikes = AppEconomy.evaluateDailyStrikes(
        currentStrikes: strikes,
        completedApps: 4,
        totalApps: 15,
      );
      expect(strikes, 3);
      expect(AppEconomy.shouldKickForStrikes(strikes), isTrue);
    });

    test('5 erişilemiyor bildirimi, ayrılma cezaları ve negatif bakiye koruması',
        () {
      final reliable = AppEconomy.entryTermsForReputation(100);

      final under = AppEconomy.inaccessibleRemovalOutcome(
        reliable,
        reportCount: 4,
      );
      expect(under.removedFromGroup, isFalse);
      expect(under.reputationDelta, 0);

      final reached = AppEconomy.inaccessibleRemovalOutcome(
        reliable,
        reportCount: 5,
      );
      expect(reached.removedFromGroup, isTrue);
      expect(reached.reputationDelta, -10);
      expect(reached.refundReturned, 40); // 80 / 2
      expect(reached.pointsBurned, 80);

      final beforeStart = AppEconomy.beforeStartOrSetupPenalty(reliable);
      expect(beforeStart.reputationDelta, -10);
      expect(beforeStart.pointsBurned, 40);
      expect(beforeStart.refundReturned, 80);

      final activeQuit = AppEconomy.activeQuitOrKickPenalty(reliable);
      expect(activeQuit.reputationDelta, -25);
      expect(activeQuit.pointsBurned, 120);
      expect(activeQuit.refundReturned, 0);

      expect(AppEconomy.applyBalanceDelta(30, -120), 0);
      expect(AppEconomy.applyReputationDelta(10, -25), 0);
    });

    test('AppState dinamik GP girişi (<20 kısıtlı, 200+ Usta 60 giriş / 40 iade +15 GP)',
        () async {
      final restrictedState = await _makeState(
        availablePoints: 1000,
        reputation: 15,
      );
      final sampleApp = Listing(
        id: 'own-group-test',
        name: 'Test Uygulaması',
        developer: 'Geliştirici',
        description: const {'tr': 'Test', 'en': 'Test'},
        categoryKey: 'cat.tools',
        reward: AppEconomy.groupEntryTotalPoints,
        verificationMode: VerificationMode.screenshotOcr,
        filledSlots: 0,
        totalSlots: AppEconomy.groupTotalSeats,
        sizeMb: 12,
        groupUrl: 'https://groups.google.com/g/test',
        playUrl: 'https://play.google.com/store/apps/details?id=com.test.app',
        isOwn: true,
        publishMode: ListingPublishMode.group,
      );
      await restrictedState.addMyListing(sampleApp);
      final g1 = restrictedState.groups.firstWhere((g) => g.isOpen);
      expect(
        await restrictedState.joinGroupWithDeposit(
          g1,
          sampleApp,
        ),
        GroupJoinResult.reputationRestricted,
      );

      final masterState = await _makeState(
        availablePoints: 100,
        reputation: 210,
      );
      await masterState.addMyListing(sampleApp);
      final gOpen = masterState.groups.firstWhere((g) => g.isOpen);
      expect(
        await masterState.joinGroupWithDeposit(
          gOpen,
          sampleApp,
        ),
        GroupJoinResult.joined,
      );
      // 100 - 60 = 40 kullanılabilir, 40 teminat kilitli.
      expect(masterState.wallet.available, 40);
      expect(masterState.wallet.locked, 40);

      // Tamamlayınca yalnızca 40 iade (ekstra puan yok) + 15 GP.
      await masterState.completeGroupSession(gOpen);
      expect(masterState.wallet.available, 80);
      expect(masterState.wallet.locked, 0);
      expect(masterState.reputation, 225);
    });
  });

  group('Parça 10D Widget Testleri (360x800 Koyu & Açık Tema)', () {
    testWidgets(
        'GroupDetailScreen ve GroupRulesSheet koyu/açık temada taşmadan ve yasaklı metinsiz çizilir',
        (tester) async {
      await setPhoneViewport(tester);

      for (final dark in [true, false]) {
        final state = await _makeState(
          dark: dark,
          availablePoints: 200,
          reputation: 100,
        );
        await state.addMyListing(
          Listing(
            id: 'join-app-$dark',
            name: 'Deneme Uygulamam',
            developer: 'Geliştirici',
            description: const {'tr': 'Test', 'en': 'Test'},
            categoryKey: 'cat.tools',
            reward: AppEconomy.groupEntryTotalPoints,
            verificationMode: VerificationMode.screenshotOcr,
            filledSlots: 0,
            totalSlots: AppEconomy.groupTotalSeats,
            sizeMb: 10,
            groupUrl: 'https://groups.google.com/g/test',
            playUrl:
                'https://play.google.com/store/apps/details?id=com.test.join',
            isOwn: true,
            publishMode: ListingPublishMode.group,
          ),
        );
        final openGroup = state.groups.firstWhere((g) => g.isOpen);

        await tester.pumpWidget(
          _wrap(state, GroupDetailScreen(key: ValueKey(dark), group: openGroup)),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Güvenilir · 100 GP → Giriş: ${AppEconomy.groupEntryTotalPoints} Puan',
          ),
          findsOneWidget,
        );
        expect(find.text('4 Aşamalı Süreç'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Kural Özeti'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Kural Özeti'), findsOneWidget);
        expect(
          find.text('Gruba Katıl (${AppEconomy.groupEntryTotalPoints} Puan)'),
          findsOneWidget,
        );
        _assertNoForbiddenWords();
        expect(tester.takeException(), isNull);

        // Kurallar rehberini aç ve 6 kademe + Sen vurgusu + 4 aşamayı doğrula.
        await tester.tap(find.text('Kurallar'));
        await tester.pumpAndSettle();

        expect(find.text('Grup Kuralları'), findsOneWidget);
        expect(find.text('1. Katılım'), findsOneWidget);
        expect(find.text('2. Kurulum Süresi'), findsOneWidget);
        expect(find.text('3. 14 Günlük Test'), findsOneWidget);
        expect(find.text('4. Tamamlama'), findsOneWidget);
        _assertNoForbiddenWords();

        await tester.scrollUntilVisible(
          find.text('Kısıtlı'),
          220,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Usta'), findsOneWidget);
        expect(find.text('Onaylı'), findsOneWidget);
        expect(find.text('Güvenilir'), findsOneWidget);
        expect(find.text('Riskli'), findsOneWidget);
        expect(find.text('Gözetim'), findsOneWidget);
        expect(find.text('Kısıtlı'), findsOneWidget);
        expect(find.text('Sen'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
        'GroupJoinScreen 5 zorunlu onay işaretlenmeden butonu pasif tutar, 5/5 sonrası katılımı açar',
        (tester) async {
      await setPhoneViewport(tester);

      for (final dark in [true, false]) {
        final state = await _makeState(
          dark: dark,
          availablePoints: 200,
          reputation: 100,
        );
        await state.addMyListing(
          Listing(
            id: 'join-app-$dark',
            name: 'Deneme Uygulamam',
            developer: 'Geliştirici',
            description: const {'tr': 'Test', 'en': 'Test'},
            categoryKey: 'cat.tools',
            reward: AppEconomy.groupEntryTotalPoints,
            verificationMode: VerificationMode.screenshotOcr,
            filledSlots: 0,
            totalSlots: AppEconomy.groupTotalSeats,
            sizeMb: 10,
            groupUrl: 'https://groups.google.com/g/test',
            playUrl:
                'https://play.google.com/store/apps/details?id=com.test.join',
            isOwn: true,
            publishMode: ListingPublishMode.group,
          ),
        );
        final openGroup = state.groups.firstWhere((g) => g.isOpen);

        await tester.pumpWidget(
          _wrap(state, GroupJoinScreen(key: ValueKey(dark), group: openGroup)),
        );
        await tester.pumpAndSettle();

        _assertNoForbiddenWords();
        expect(tester.takeException(), isNull);

        // 0/5 onayda Gruba Katıl butonu pasif olmalı.
        final confirmButtonFinder = find.widgetWithText(
          FilledButton,
          'Gruba Katıl',
        );
        expect(
          tester.widget<FilledButton>(confirmButtonFinder).onPressed,
          isNull,
        );

        const commitments = [
          "Google Group veya test listesini Kapalı Test'e ekledim",
          'Uygulamam ücretliyse ücretsiz test erişimi tanımladım',
          'Uygulamam Android 10 (API 29) ve üzeri cihazlarla uyumlu',
          '14 gün boyunca düzenli test yapmayı kabul ediyorum',
          'Geri bildirimlerde saygılı ve yapıcı olacağım',
        ];

        for (var i = 0; i < commitments.length; i++) {
          final target = find.text(commitments[i]);
          await tester.scrollUntilVisible(
            target,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(target);
          await tester.pumpAndSettle();

          final btn = tester.widget<FilledButton>(confirmButtonFinder);
          if (i < commitments.length - 1) {
            expect(btn.onPressed, isNull);
          } else {
            expect(btn.onPressed, isNotNull);
          }
        }

        // 5/5 onay sonrası Gruba Katıl çalışır ve 100 puan düşer (70 kilitli).
        await tester.tap(confirmButtonFinder);
        await tester.pumpAndSettle();
        expect(
          state.wallet.available,
          200 - AppEconomy.groupEntryTotalPoints,
        );
        expect(state.wallet.locked, AppEconomy.groupRefundableDeposit);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
