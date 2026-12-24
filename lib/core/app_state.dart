import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show Locale, ThemeMode;

import '../data/repository.dart';
import '../models/models.dart';
import 'app_config.dart';
import 'auth/auth_repository.dart';
import 'economy/app_economy.dart';
import 'monetization/ad_service.dart';
import 'notifications/notification_scheduler.dart';
import 'notifications/push_notification_service.dart';
import 'services/app_logger.dart';
import 'services/clock.dart';
import 'services/escrow_engine.dart';
import 'services/external_link_launcher.dart';
import 'services/preferences_store.dart';
import 'services/version_checker.dart';
import 'verification/ocr_provider.dart';
import 'verification/screenshot_metadata.dart';
import 'verification/verification_decision_engine.dart';
import 'verification/verification_service.dart';

enum JoinCheck { ok, already, full, trustTooLow }

/// Ekranda gösterilen ceza/onay bildirimi.
class AppNotice {
  const AppNotice(this.event, this.listingName);
  final EscrowEvent event;
  final String listingName;
}

/// Uygulamanın yerel durumu. Puan ve durum kuralları [EscrowEngine] içindedir;
/// burada depo, kalıcı ayarlar, kimlik doğrulama ve bildirim planlaması birleştirilir.
class AppState extends ChangeNotifier {
  AppState(
    this.repo, {
    OcrProvider? ocrProvider,
    ScreenshotMetadataReader? metadataReader,
    PreferencesStore? prefs,
    AuthRepository? auth,
    NotificationScheduler? notifications,
    PushNotificationService? pushService,
    AdService? adService,
    ExternalLinkLauncher? linkLauncher,
    Clock? exploreClock,
    this.systemLocale,
  })  : prefs = prefs ?? InMemoryPreferencesStore(),
        auth = auth ??
            MockAuthRepository(
              prefs: prefs,
              clock: repo.clock,
            ),
        notifications =
            notifications ?? MockNotificationScheduler(clock: repo.clock),
        pushService = pushService ?? MockPushNotificationService(),
        adService = adService ?? const DisabledAdService(),
        linkLauncher =
            linkLauncher ?? const MethodChannelExternalLinkLauncher(),
        exploreClock = exploreClock ?? repo.clock,
        verification = VerificationService(
          clock: repo.clock,
          ocrProvider: ocrProvider ?? MockOcrProvider(),
          metadataReader: metadataReader ?? MockScreenshotMetadataReader(),
        );

  final Repository repo;
  final PreferencesStore prefs;
  final AuthRepository auth;
  final NotificationScheduler notifications;
  final PushNotificationService pushService;
  final AdService adService;
  final ExternalLinkLauncher linkLauncher;

  /// Keşfet 30 sn dışarıda kalma ölçümü için gerçek zamanlı UTC saat.
  /// Yerel demo modunda `repo.clock` sabitlenmiş [FakeClock] olsa bile gerçek cihazda akar.
  final Clock exploreClock;
  final VerificationService verification;
  final Locale? systemLocale;
  final Random _rnd = Random();

  AppLangPreference langPreference = AppLangPreference.system;
  AppLang lang = AppLang.tr;

  /// Varsayılan modern koyu tema.
  ThemeMode themeMode = ThemeMode.dark;
  bool remindersEnabled = true;
  bool onboardingSeen = false;
  AuthUser? currentUser;
  String? persistedSessionSummary;

  int tab = 0;
  int addListingSignal = 0;
  bool preferDiscoverAddMode = false;
  String? reportTestId;

  List<Listing> pool = [];
  List<DiscoverItem> discoverItems = [];
  List<Listing> myListings = [];
  List<BetaGroup> groups = [];
  List<ActiveTest> tests = [];
  List<AppNotificationItem> inboxNotifications = [];
  final Set<String> _dismissedNotificationIds = {};
  NotificationPreferences notificationPrefs = const NotificationPreferences();
  AppVersionConfig? versionConfig;
  bool updateBannerDismissed = false;
  bool pushPromptShown = false;
  bool googleGroupSetupDone = false;
  Set<int> playConsoleSteps = {};
  final Map<String, DiscoverProgress> discoverProgress = {};
  int discoverEarnedPoints = 0;
  int spentPoints = 0;
  int groupDepositedPoints = 0;
  int groupRefundedPoints = 0;
  final Map<String, GroupEntryTerms> _groupEntryTermsById = {};
  final Map<String, int> _inaccessibleCounts = {};
  final Set<String> _myInaccessibleReports = {};
  final Map<String, List<Tester>> testers = {};
  final List<AppNotice> notices = [];
  final Set<String> _reportedTargets = {};
  Wallet wallet = Wallet();
  bool isLoading = false;
  String? loadErrorKey;
  bool _permissionAsked = false;
  bool _secondaryInitialized = false;

  Clock get clock => repo.clock;
  DateTime get now => clock.now();
  bool get isSignedIn => currentUser != null;

  /// Cihaz sistem dilini çözer (`tr` -> Türkçe, diğer tüm diller -> İngilizce).
  AppLang resolveSystemLang() {
    final locale = systemLocale ?? PlatformDispatcher.instance.locale;
    return locale.languageCode.toLowerCase() == 'tr' ? AppLang.tr : AppLang.en;
  }

  /// İlk açılışta yalnızca zorunlu tercihleri ve yerel oturumu okur.
  /// `deferSecondary == true` iken bildirim ve ağ kurulumu ilk kareden sonra çalışır.
  Future<void> init({bool deferSecondary = false}) async {
    final savedLang = await prefs.getString(PrefKeys.lang);
    if (savedLang == AppLangPreference.en.code) {
      langPreference = AppLangPreference.en;
      lang = AppLang.en;
    } else if (savedLang == AppLangPreference.tr.code) {
      langPreference = AppLangPreference.tr;
      lang = AppLang.tr;
    } else {
      langPreference = AppLangPreference.system;
      lang = resolveSystemLang();
    }

    final savedTheme = await prefs.getString(PrefKeys.theme);
    if (savedTheme == 'light') {
      themeMode = ThemeMode.light;
    } else {
      themeMode = ThemeMode.dark;
    }

    final savedReminders = await prefs.getBool(PrefKeys.remindersEnabled);
    if (savedReminders != null) remindersEnabled = savedReminders;

    final savedPushPrompt = await prefs.getBool(PrefKeys.pushPromptShown);
    if (savedPushPrompt != null) pushPromptShown = savedPushPrompt;

    final savedGroupSetup = await prefs.getBool(PrefKeys.googleGroupSetupDone);
    if (savedGroupSetup != null) googleGroupSetupDone = savedGroupSetup;

    final savedGroupPref = await prefs.getBool(PrefKeys.prefGroupReminders);
    final savedUpdatePref = await prefs.getBool(PrefKeys.prefAppUpdates);
    final savedCampPref = await prefs.getBool(PrefKeys.prefCampaigns);
    notificationPrefs = NotificationPreferences(
      groupReminders: savedGroupPref ?? remindersEnabled,
      appUpdates: savedUpdatePref ?? true,
      campaigns: savedCampPref ?? true,
    );

    final savedDismissed =
        await prefs.getString(PrefKeys.dismissedNotificationIds);
    if (savedDismissed != null && savedDismissed.isNotEmpty) {
      _dismissedNotificationIds
        ..clear()
        ..addAll(savedDismissed.split(',').where((e) => e.trim().isNotEmpty));
    }

    final savedOnboarding = await prefs.getBool(PrefKeys.onboardingSeen);
    if (savedOnboarding != null) onboardingSeen = savedOnboarding;

    final savedGuide = await prefs.getString(PrefKeys.playConsoleGuideSteps);
    if (savedGuide != null && savedGuide.isNotEmpty) {
      playConsoleSteps = savedGuide
          .split(',')
          .map(int.tryParse)
          .whereType<int>()
          .where((i) => i >= 0 && i < 4)
          .toSet();
    }

    persistedSessionSummary = await prefs.getString(PrefKeys.sessionSummary);
    currentUser = await auth.currentUser();

    if (!deferSecondary) {
      await initSecondary();
    }
  }

  /// İlk kare çizildikten sonra bildirim, reklam ve ilk veri yüklemesini güvenli yürütür.
  Future<void> initSecondary() async {
    if (_secondaryInitialized) return;
    _secondaryInitialized = true;
    try {
      await notifications.init();
    } catch (e, st) {
      AppLogger.error('notifications.init failed', error: e, stackTrace: st);
    }
    try {
      await pushService.init(
        onRouteRequested: handleNotificationRoute,
        onTokenChanged: _registerPushTokenSafe,
        onForegroundMessage: _onForegroundPush,
      );
      await pushService.syncTopicPreferences(notificationPrefs);
      if (isSignedIn) {
        final token = await pushService.getToken();
        if (token != null) {
          await _registerPushTokenSafe(token);
        }
      }
    } catch (e, st) {
      AppLogger.error('pushService.init failed', error: e, stackTrace: st);
    }
    try {
      await adService.init();
    } catch (e, st) {
      AppLogger.error('adService.init failed', error: e, stackTrace: st);
    }
    await refreshData();
  }

  Future<void> refreshData() async {
    isLoading = true;
    loadErrorKey = null;
    notifyListeners();
    try {
      await _loadRepoData();
    } catch (e, st) {
      loadErrorKey = 'error.network';
      AppLogger.error('refreshData failed', error: e, stackTrace: st);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadRepoData() async {
    pool = await repo.fetchPool();
    discoverItems = await repo.fetchDiscoverItems();
    myListings = await repo.fetchMyListings();
    groups = await repo.fetchGroups();
    tests = await repo.fetchActiveTests();
    wallet = await repo.fetchWallet();
    final rawNotifs = await repo.fetchNotifications();
    inboxNotifications = rawNotifs
        .where((n) => !_dismissedNotificationIds.contains(n.id))
        .toList();
    versionConfig = await repo.fetchAppVersionConfig();
    if (AppConfig.isSupabaseConfigured && isSignedIn) {
      notificationPrefs = await repo.fetchNotificationPreferences();
      remindersEnabled = notificationPrefs.groupReminders;
    }
    testers.clear();
    for (final l in myListings) {
      testers[l.id] = await repo.fetchTesters(l.id);
    }
  }

  // ---- Tanıtım ve Kimlik Doğrulama ----
  Future<void> completeOnboarding() async {
    onboardingSeen = true;
    await prefs.setBool(PrefKeys.onboardingSeen, true);
    notifyListeners();
  }

  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final res = await auth.signInWithEmail(email: email, password: password);
    if (res.success && res.user != null) {
      currentUser = res.user;
      await _persistSessionSummary();
      notifyListeners();
    }
    return res;
  }

  Future<AuthResult> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final res = await auth.registerWithEmail(
      email: email,
      password: password,
      displayName: displayName,
    );
    if (res.success && res.user != null) {
      currentUser = res.user;
      await _persistSessionSummary();
      notifyListeners();
    }
    return res;
  }

  Future<AuthResult> signInWithGoogle() async {
    final res = await auth.signInWithGoogle();
    if (res.success && res.user != null) {
      currentUser = res.user;
      await _persistSessionSummary();
      notifyListeners();
    }
    return res;
  }

  Future<void> signOut() async {
    await auth.signOut();
    currentUser = null;
    tab = 0;
    await prefs.remove(PrefKeys.sessionSummary);
    persistedSessionSummary = null;
    notifyListeners();
  }

  /// Play Store uyumlu hesap silme:
  /// Hesap, planlı bildirimler, aktif slotlar, puanlar ve yerel oturum özeti temizlenir.
  Future<void> deleteAccount() async {
    await notifications.cancelAll();
    await auth.deleteAccount();
    await repo.resetLocalData();
    await _loadRepoData();
    currentUser = null;
    notices.clear();
    _reportedTargets.clear();
    discoverProgress.clear();
    discoverEarnedPoints = 0;
    spentPoints = 0;
    groupDepositedPoints = 0;
    groupRefundedPoints = 0;
    _groupEntryTermsById.clear();
    _inaccessibleCounts.clear();
    _myInaccessibleReports.clear();
    reportTestId = null;
    tab = 0;
    persistedSessionSummary = null;
    playConsoleSteps = {};
    await prefs.remove(PrefKeys.sessionSummary);
    await prefs.remove(PrefKeys.playConsoleGuideSteps);
    notifyListeners();
  }

  // ---- Ayarlar ----
  Future<void> setLangPreference(AppLangPreference pref) async {
    langPreference = pref;
    lang = switch (pref) {
      AppLangPreference.system => resolveSystemLang(),
      AppLangPreference.tr => AppLang.tr,
      AppLangPreference.en => AppLang.en,
    };
    await prefs.setString(PrefKeys.lang, pref.code);
    if (remindersEnabled) {
      for (final t in tests) {
        if (t.status == TestStatus.active) {
          await notifications.scheduleForSession(
            session: t.session,
            appName: t.listing.name,
            lang: lang,
          );
        }
      }
    }
    notifyListeners();
  }

  Future<void> setLang(AppLang value) => setLangPreference(
        value == AppLang.tr ? AppLangPreference.tr : AppLangPreference.en,
      );

  Future<void> setDark(bool dark) async {
    themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    await prefs.setString(PrefKeys.theme, dark ? 'dark' : 'light');
    notifyListeners();
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    remindersEnabled = enabled;
    await prefs.setBool(PrefKeys.remindersEnabled, enabled);
    if (enabled) {
      await notifications.requestPermission();
      _permissionAsked = true;
      for (final t in tests) {
        if (t.status == TestStatus.active) {
          await notifications.scheduleForSession(
            session: t.session,
            appName: t.listing.name,
            lang: lang,
          );
        }
      }
    } else {
      await notifications.cancelAll();
    }
    notifyListeners();
  }

  void goTab(int index) {
    tab = index;
    notifyListeners();
  }

  /// Keşfet'teki "Kendi uygulamanı ekle" bağlantısından Uygulamalarım ekleme formunu açar.
  void requestAddListing({bool forDiscover = false}) {
    preferDiscoverAddMode = forDiscover;
    tab = 2;
    addListingSignal++;
    notifyListeners();
  }

  // ---- Keşfet (3 Adımlı Hızlı Test Akışı) ----
  DiscoverProgress progressForDiscover(String itemId) =>
      discoverProgress.putIfAbsent(itemId, () => DiscoverProgress(itemId: itemId));

  int get discoverCompletedTodayCount {
    final today = now.toUtc();
    return discoverProgress.values.where((p) {
      final at = p.completedAtUtc?.toUtc();
      if (!p.completed || at == null) return false;
      return at.year == today.year &&
          at.month == today.month &&
          at.day == today.day;
    }).length;
  }

  bool get isDiscoverDailyLimitReached =>
      discoverCompletedTodayCount >= AppEconomy.discoverDailyLimit;

  Future<bool> openExternalUrl(String url) => linkLauncher.openUrl(url);

  /// Doğrudan `market://details?id=<pkg>` öncelikli Play Store sayfasını açar (fallback HTTPS).
  Future<bool> openPlayStoreListing(DiscoverItem item) async {
    final pkg = item.packageId;
    if (pkg != null && pkg.isNotEmpty) {
      final ok = await linkLauncher.openPlayStoreListing(pkg);
      if (ok) return true;
    }
    if (item.hasExternalLink) {
      return linkLauncher.openUrl(item.playStoreUrl);
    }
    return false;
  }

  /// Adım 2 ("Uygulamayı Aç" / "Uygulamaya Dön"):
  /// Yasaklı izin eklemeden doğrudan launcher intent ile uygulamayı açmayı dener;
  /// açılamazsa Play Store'a (`market://details?id=...`) düşer ve sonucu döndürür.
  Future<AppLaunchStatus> openDiscoverApp(DiscoverItem item) async {
    final pkg = item.packageId;
    if (pkg != null && pkg.isNotEmpty) {
      final status = await linkLauncher.launchApp(pkg);
      if (status == AppLaunchStatus.opened ||
          status == AppLaunchStatus.openedStore) {
        return status;
      }
      if (item.hasExternalLink) {
        final opened = await linkLauncher.openUrl(item.playStoreUrl);
        return opened ? AppLaunchStatus.openedStore : status;
      }
      return status;
    }
    if (item.hasExternalLink) {
      final opened = await linkLauncher.openUrl(item.playStoreUrl);
      return opened ? AppLaunchStatus.openedStore : AppLaunchStatus.error;
    }
    return AppLaunchStatus.error;
  }

  void markDiscoverInstallPending(String itemId) {
    final p = progressForDiscover(itemId);
    if (!p.installDone) {
      p.awaitingInstallReturn = true;
      notifyListeners();
    }
  }

  void markDiscoverInstallDone(String itemId) {
    final p = progressForDiscover(itemId);
    p.awaitingInstallReturn = false;
    if (!p.installDone) {
      p.installDone = true;
      notifyListeners();
    }
  }

  bool startDiscoverExplore(String itemId) {
    final p = progressForDiscover(itemId);
    if (!p.installDone || p.exploreDone) return false;
    // Birikmiş `exploredSeconds` kesinlikle sıfırlanmaz.
    p.openedAtUtc = exploreClock.now().toUtc();
    p.pausedAtUtc = null;
    notifyListeners();
    return true;
  }

  /// Uygulama arka plana geçtiğinde (`paused`) dışarı çıkış anını yalnızca bir kez kaydeder.
  /// `inactive` / `hidden` içinde çağrılmaz; kullanıcı ana ekrandan veya Play Store'dan açsa bile çalışır.
  void pauseDiscoverExplore(String itemId) {
    final p = progressForDiscover(itemId);
    if (!p.installDone || p.exploreDone || p.awaitingInstallReturn) return;
    p.pausedAtUtc ??= exploreClock.now().toUtc();
  }

  /// Uygulamadan geri dönüldüğünde (`resumed`) dışarıda geçen gerçek süreyi biriktirir.
  /// Sayaç uygulama içinde kendi kendine akmaz; gerçek `paused -> resumed` süresi toplanır.
  int resumeDiscoverExplore(String itemId) {
    final p = progressForDiscover(itemId);
    if (p.awaitingInstallReturn) {
      p.awaitingInstallReturn = false;
      p.installDone = true;
      p.pausedAtUtc = null;
      p.openedAtUtc = null;
      notifyListeners();
      return p.exploredSeconds;
    }
    final anchor = p.pausedAtUtc ?? p.openedAtUtc;
    if (anchor == null || p.exploreDone) return p.exploredSeconds;
    final delta = exploreClock.now().toUtc().difference(anchor).inSeconds;
    if (delta > 0) {
      p.exploredSeconds = (p.exploredSeconds + delta).clamp(0, 3600);
    }
    p.pausedAtUtc = null;
    p.openedAtUtc = null;
    if (p.exploredSeconds >= AppEconomy.discoverExploreSeconds) {
      p.exploreDone = true;
    } else {
      p.earlyReturnCount++;
    }
    notifyListeners();
    return p.exploredSeconds;
  }

  void debugCompleteDiscoverExplore(String itemId) {
    final p = progressForDiscover(itemId);
    if (!p.installDone) p.installDone = true;
    p.awaitingInstallReturn = false;
    p.openedAtUtc = null;
    p.pausedAtUtc = null;
    p.exploredSeconds = AppEconomy.discoverExploreSeconds + 4;
    p.exploreDone = true;
    notifyListeners();
  }

  bool hasOpenedReview(String itemId) =>
      progressForDiscover(itemId).reviewOpened;

  void markDiscoverReviewOpened(String itemId) {
    final p = progressForDiscover(itemId);
    if (!p.reviewOpened) {
      p.reviewOpened = true;
      notifyListeners();
    }
  }

  Future<DiscoverClaimResult> completeDiscoverItem({
    required DiscoverItem item,
    int rating = 5,
    String feedback = '',
    bool requireReviewOpened = false,
  }) async {
    final p = progressForDiscover(item.id);
    if (p.completed) return DiscoverClaimResult.alreadyCompleted;
    if (isDiscoverDailyLimitReached) {
      return DiscoverClaimResult.dailyLimitReached;
    }
    if (!p.installDone || !p.exploreDone) {
      return DiscoverClaimResult.stepsIncomplete;
    }
    if (requireReviewOpened && !p.reviewOpened) {
      return DiscoverClaimResult.stepsIncomplete;
    }
    if (rating < 1 || rating > 5) return DiscoverClaimResult.invalidRating;
    final cleanFeedback = feedback.trim();
    if (cleanFeedback.isNotEmpty &&
        cleanFeedback.length < AppEconomy.discoverMinFeedbackChars) {
      return DiscoverClaimResult.feedbackTooShort;
    }

    p.completed = true;
    p.completedAtUtc = now.toUtc();
    p.rating = rating;
    p.feedback = cleanFeedback;
    if (item.remainingSlots > 0) item.remainingSlots--;
    discoverEarnedPoints += item.rewardPoints;
    _recomputeWallet();
    await repo.saveWallet(wallet);
    await _persistSessionSummary();
    notifyListeners();
    return DiscoverClaimResult.claimed;
  }

  void _recomputeWallet() {
    final earnedFromTests = tests.fold(0, (a, t) => a + t.earned);
    wallet.available = (earnedFromTests +
            discoverEarnedPoints +
            groupRefundedPoints -
            spentPoints)
        .clamp(0, 1000000);
    wallet.locked =
        tests.fold(0, (a, t) => a + t.lockedLeft) + groupDepositedPoints;
  }

  void openReport(String testId) {
    reportTestId = testId;
    tab = 3;
    notifyListeners();
  }

  // ---- Test akışı ----
  ActiveTest? testFor(String listingId) {
    for (final t in tests) {
      if (t.id == listingId) return t;
    }
    return null;
  }

  bool get hasDelayedTest =>
      tests.any((t) => t.status == TestStatus.active && t.isDelayed);

  /// Aktif testlerde açık veya gecikmede bir kontrol ya da bekleyen bildirim var mı?
  bool get hasPendingAlert {
    if (notices.isNotEmpty) return true;
    for (final t in tests) {
      if (t.status != TestStatus.active) continue;
      final cp = t.nextCheckpoint;
      if (cp == null) continue;
      final st = t.stateOf(cp);
      if (st == CheckpointState.open || st == CheckpointState.delayed) {
        return true;
      }
    }
    return false;
  }

  /// Kendi ilanına yeni testçi alımı duruyor mu (3 günden fazla geciken görev).
  bool get listingPaused =>
      EscrowEngine.isListingPaused(tests.map((t) => t.session), now);

  bool get canOpenListing => TrustPolicy.canOpenListing(
      trust: wallet.trust, ownListings: myListings.length);

  JoinCheck joinCheck(Listing l) {
    if (testFor(l.id) != null) return JoinCheck.already;
    if (!l.hasFreeSlot) return JoinCheck.full;
    if (!TrustPolicy.canJoin(
        trust: wallet.trust, reward: l.reward, tier: l.tier)) {
      return JoinCheck.trustTooLow;
    }
    return JoinCheck.ok;
  }

  Future<bool> joinTest(Listing listing) async {
    if (joinCheck(listing) != JoinCheck.ok) return false;
    final test = await repo.joinListing(listing);
    listing.filledSlots++;
    tests.add(test);
    if (remindersEnabled) {
      if (!_permissionAsked) {
        _permissionAsked = true;
        await notifications.requestPermission();
      }
      await notifications.scheduleForSession(
        session: test.session,
        appName: listing.name,
        lang: lang,
      );
    }
    await _afterChange(const []);
    return true;
  }

  /// Rastgele kısa oturum kodu, ör. K7-42.
  String newSessionCode(ActiveTest test) {
    const letters = 'ABCDEFGHJKLMNPRSTUVYZ';
    final code = '${letters[_rnd.nextInt(letters.length)]}'
        '${2 + _rnd.nextInt(8)}-'
        '${10 + _rnd.nextInt(90)}';
    test.sessionCode = code;
    notifyListeners();
    return code;
  }

  Future<VerificationOutcome> evaluateScenario({
    required ActiveTest test,
    required int checkpoint,
    required VerificationScenario scenario,
  }) {
    return verification.runScenario(
      scenario: scenario,
      checkpointDay: checkpoint,
      appName: test.listing.name,
      previousHashes: test.previousHashes,
      sessionCode: test.sessionCode,
      lowTextMode: test.listing.isLowTextCategory,
    );
  }

  Future<VerificationOutcome> evaluatePickedImage({
    required ActiveTest test,
    required int checkpoint,
    required String sourcePath,
    required Uint8List imageBytes,
  }) {
    return verification.evaluatePickedImage(
      sourcePath: sourcePath,
      imageBytes: imageBytes,
      checkpointDay: checkpoint,
      appName: test.listing.name,
      previousHashes: test.previousHashes,
      sessionCode: test.sessionCode,
      lowTextMode: test.listing.isLowTextCategory,
    );
  }

  Future<bool> completeCheckpoint(
      ActiveTest t, int cp, CheckinEntry entry) async {
    final result = await repo.submitCheckpoint(t, cp, entry);
    if (result.accepted &&
        entry.verificationDecision == VerificationDecision.suspicious &&
        myListings.isNotEmpty) {
      final targetId = myListings.first.id;
      final reviewTester = Tester(
        id: 'QA-${t.id.toUpperCase()}-G$cp',
        status: TesterStatus.active,
        flagged: true,
        flagReasonKey: entry.reasonCode?.l10nKey,
        verificationDecision: VerificationDecision.suspicious,
        dHash: entry.dHash,
        pendingCheckpoint: cp,
        escrowSession: t.session,
      );
      await repo.saveTester(targetId, reviewTester);
      testers[targetId] = await repo.fetchTesters(targetId);
    }
    await _afterChange(result.events);
    return result.accepted;
  }

  Future<void> leaveTest(ActiveTest t) async {
    final events = await repo.leaveTest(t);
    await notifications.cancelForSession(t.session.id);
    await _afterChange(events);
  }

  /// Simülasyon: sahte UTC saati ileri sarar ve tüm oturumları yeniden değerlendirir.
  Future<void> advanceClock(Duration d) async {
    final c = clock;
    if (c is FakeClock) c.advance(d);
    final events = await repo.tick();
    await _afterChange(events);
  }

  void dismissNotice(AppNotice n) {
    notices.remove(n);
    notifyListeners();
  }

  Future<void> _afterChange(List<EscrowEvent> events) async {
    for (final e in events) {
      if (e.trustDelta != 0) {
        wallet.trust = TrustPolicy.apply(wallet.trust, e.trustDelta);
      }
      final test = testFor(e.sessionId);
      if (e.slotReleased && test != null) {
        test.listing.filledSlots = max(0, test.listing.filledSlots - 1);
      }
      if (e.type == EscrowEventType.completed ||
          e.type == EscrowEventType.forfeited) {
        await notifications.cancelForSession(e.sessionId);
      }
      if (test != null &&
          (e.type == EscrowEventType.forfeited ||
              e.type == EscrowEventType.autoApproved ||
              e.type == EscrowEventType.approved ||
              e.type == EscrowEventType.objected)) {
        notices.add(AppNotice(e, test.listing.name));
      }
    }
    if (notices.length > 6) notices.removeRange(0, notices.length - 6);
    _recomputeWallet();
    await repo.saveWallet(wallet);
    await _persistSessionSummary();
    notifyListeners();
  }

  Future<void> _persistSessionSummary() async {
    if (currentUser == null) return;
    final summary = jsonEncode({
      'user': currentUser!.email,
      'activeTests': [
        for (final t in tests)
          if (t.status == TestStatus.active)
            {'id': t.id, 'name': t.listing.name, 'day': t.day},
      ],
      'available': wallet.available,
      'locked': wallet.locked,
      'trust': wallet.trustScore,
    });
    persistedSessionSummary = summary;
    await prefs.setString(PrefKeys.sessionSummary, summary);
  }

  // ---- Topluluk Güvenliği (UGC Şikâyet) ----
  bool hasReported(ReportTargetType targetType, String targetId) {
    final reporterId = currentUser?.id ?? 'local-anon';
    return _reportedTargets.contains('$reporterId:${targetType.name}:$targetId');
  }

  Future<ReportResult> submitContentReport({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    String details = '',
  }) async {
    final reporterId = currentUser?.id ?? 'local-anon';
    final report = ContentReport(
      reporterId: reporterId,
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      details: details.trim(),
    );
    if (_reportedTargets.contains(report.dedupeKey)) {
      return ReportResult.duplicate;
    }
    final result = await repo.submitReport(report);
    if (result == ReportResult.submitted || result == ReportResult.duplicate) {
      _reportedTargets.add(report.dedupeKey);
      notifyListeners();
    }
    return result;
  }

  // ---- Play Console Kurulum Rehberi & Gruplar & Uygulamalarım ----
  int get playConsoleCompletedCount => playConsoleSteps.length;
  bool get isPlayConsoleReady => playConsoleSteps.length >= 4;

  Future<void> togglePlayConsoleStep(int index) async {
    if (index < 0 || index >= 4) return;
    final next = Set<int>.of(playConsoleSteps);
    if (next.contains(index)) {
      next.remove(index);
    } else {
      next.add(index);
    }
    playConsoleSteps = next;
    final encoded = (next.toList()..sort()).join(',');
    await prefs.setString(PrefKeys.playConsoleGuideSteps, encoded);
    notifyListeners();
  }

  Future<bool> joinGroupWithApp(BetaGroup group, Listing myListing) async {
    final updated = await repo.joinGroup(group.id, myListing);
    if (updated == null) return false;
    groups = await repo.fetchGroups();
    notifyListeners();
    return true;
  }

  int get reputation => wallet.reputation;
  GroupEntryTerms get groupEntryTerms =>
      AppEconomy.entryTermsForReputation(reputation);

  int inaccessibleCountFor(String groupId, String listingId) =>
      _inaccessibleCounts['$groupId:$listingId'] ?? 0;

  bool hasReportedInaccessible(String groupId, String listingId) =>
      _myInaccessibleReports.contains('$groupId:$listingId');

  /// Aktif gruptaki bir uygulama için erişilemiyor bildirimi kaydeder.
  /// Sayaç 5'e ulaşınca [AppEconomy.inaccessibleRemovalOutcome] sonucunu döndürür.
  Future<GroupPenaltyOutcome> reportGroupAppInaccessible({
    required BetaGroup group,
    required GroupMemberApp member,
  }) async {
    final key = '${group.id}:${member.listingId}';
    if (!_myInaccessibleReports.contains(key)) {
      _myInaccessibleReports.add(key);
      _inaccessibleCounts[key] = (_inaccessibleCounts[key] ?? 0) + 1;
      await submitContentReport(
        targetType: ReportTargetType.listing,
        targetId: member.listingId,
        reason: ReportReason.harmfulOrFake,
        details: 'Inaccessible in ${group.id}',
      );
    }
    final count = _inaccessibleCounts[key] ?? 0;
    final terms = _groupEntryTermsById[group.id] ?? groupEntryTerms;
    final outcome = AppEconomy.inaccessibleRemovalOutcome(
      terms,
      reportCount: count,
    );
    notifyListeners();
    return outcome;
  }

  /// Güven Puanı kademesine göre dinamik giriş puanıyla gruba katılır.
  Future<GroupJoinResult> joinGroupWithDeposit(
    BetaGroup group,
    Listing myListing,
  ) async {
    final terms = groupEntryTerms;
    if (!terms.canJoin) return GroupJoinResult.reputationRestricted;
    if (!group.isOpen) return GroupJoinResult.groupClosed;
    if (group.hasMyApp) return GroupJoinResult.alreadyJoined;
    if (wallet.available < terms.entryPoints) {
      return GroupJoinResult.insufficientPoints;
    }
    final updated = await repo.joinGroup(group.id, myListing);
    if (updated == null) return GroupJoinResult.groupClosed;
    spentPoints += terms.entryPoints;
    groupDepositedPoints += terms.refundPoints;
    _groupEntryTermsById[group.id] = terms;
    _recomputeWallet();
    await repo.saveWallet(wallet);
    await _persistSessionSummary();
    groups = await repo.fetchGroups();
    notifyListeners();
    return GroupJoinResult.joined;
  }

  /// 14 gün sonunda ekstra puan olmadan yalnızca kademe iade tutarı döner ve +15 GP eklenir.
  Future<void> completeGroupSession(BetaGroup group) async {
    if (group.status == BetaGroupStatus.completed) return;
    final terms = _groupEntryTermsById[group.id] ?? groupEntryTerms;
    final refund = terms.refundPoints > 0
        ? terms.refundPoints
        : AppEconomy.groupRefundableDeposit;
    group.status = BetaGroupStatus.completed;
    group.currentDay = AppEconomy.groupDurationDays;
    if (groupDepositedPoints >= refund) {
      groupDepositedPoints -= refund;
      groupRefundedPoints += refund;
    }
    wallet.reputation = AppEconomy.applyReputationDelta(
      wallet.reputation,
      AppEconomy.reputationFinishBonus,
    );
    wallet.trust = TrustPolicy.apply(
      wallet.trust,
      AppEconomy.groupCompletionTrustBonus,
    );
    _recomputeWallet();
    await repo.saveWallet(wallet);
    await _persistSessionSummary();
    notifyListeners();
  }

  /// Kendi uygulamasını Keşfet (`25/hak`) veya Kapalı Beta (`150`) olarak ekler.
  Future<bool> publishApp({
    required Listing listing,
    required int costPoints,
  }) async {
    if (costPoints > 0 && wallet.available < costPoints) return false;
    if (costPoints > 0) {
      spentPoints += costPoints;
      if (listing.publishMode == ListingPublishMode.group) {
        groupDepositedPoints += AppEconomy.groupRefundableDeposit;
      }
      _recomputeWallet();
      await repo.saveWallet(wallet);
    }
    await addMyListing(listing);
    if (listing.publishMode == ListingPublishMode.discover) {
      discoverItems.insert(
        0,
        DiscoverItem(
          id: listing.id,
          name: listing.name,
          developer: listing.developer,
          categoryKey: listing.categoryKey,
          description: listing.description,
          playStoreUrl: listing.playUrl,
          remainingSlots: listing.totalSlots,
          totalSlots: listing.totalSlots,
          rewardPoints: AppEconomy.discoverRewardPoints,
          iconIndex: listing.iconIndex,
          colorIndex: listing.colorIndex,
          iconUrl: listing.iconUrl,
          iconAssetPath: listing.iconAssetPath,
          iconBytes: listing.iconBytes,
          isOwn: true,
          testInstructions: listing.testInstructions,
        ),
      );
      notifyListeners();
    }
    return true;
  }

  Future<void> markGoogleGroupSetupDone() async {
    if (googleGroupSetupDone) return;
    googleGroupSetupDone = true;
    await prefs.setBool(PrefKeys.googleGroupSetupDone, true);
    notifyListeners();
  }

  Future<void> toggleMyListingPaused(Listing listing) async {
    final next = !listing.isPaused;
    listing.isPaused = next;
    await repo.setMyListingPaused(listing.id, paused: next);
    notifyListeners();
  }

  String developerDisplayFor(Listing l) {
    if (l.isOwn) {
      final name = currentUser?.displayName.trim() ?? '';
      if (name.isNotEmpty) return name;
    }
    return l.developer;
  }

  // ---- Geliştirici paneli ----
  Future<void> addMyListing(Listing l) async {
    await repo.addMyListing(l);
    myListings.add(l);
    testers[l.id] = [];
    notifyListeners();
  }

  /// [approve] true: gönderim onaylanır, false: itiraz edilir (elenir).
  /// Bağlı [EscrowSession] varsa [EscrowEngine] üzerinde anında işlenir.
  Future<void> resolveTester(String listingId, Tester t,
      {required bool approve}) async {
    final events =
        await repo.reviewTesterSubmission(listingId, t, approve: approve);
    testers[listingId] = await repo.fetchTesters(listingId);
    await _afterChange(events);
  }

  // ---- Bildirim Kutusu, FCM ve Sürüm Kontrolü ----

  int get unreadNotificationCount =>
      inboxNotifications.where((n) => !n.isRead).length;

  AppVersionStatus get versionStatus => evaluateAppVersion(
        currentVersion: AppConfig.appVersion,
        config: versionConfig,
      );

  bool get shouldPromptPushPermission => isSignedIn && !pushPromptShown;

  void dismissUpdateBanner() {
    updateBannerDismissed = true;
    notifyListeners();
  }

  Future<void> markPushPromptHandled({
    required bool requestSystemPermission,
  }) async {
    pushPromptShown = true;
    await prefs.setBool(PrefKeys.pushPromptShown, true);
    if (requestSystemPermission) {
      final granted = await pushService.requestPermission();
      if (granted) {
        await pushService.syncTopicPreferences(notificationPrefs);
        final token = await pushService.getToken();
        if (token != null) {
          await _registerPushTokenSafe(token);
        }
      }
    }
    notifyListeners();
  }

  Future<void> refreshNotifications() async {
    final raw = await repo.fetchNotifications();
    inboxNotifications = raw
        .where((n) => !_dismissedNotificationIds.contains(n.id))
        .toList();
    notifyListeners();
  }

  Future<void> _persistDismissedNotifications() async {
    await prefs.setString(
      PrefKeys.dismissedNotificationIds,
      _dismissedNotificationIds.join(','),
    );
  }

  Future<({AppNotificationItem item, int index})?> deleteNotification(
    String notificationId,
  ) async {
    final idx = inboxNotifications.indexWhere((n) => n.id == notificationId);
    if (idx < 0) return null;
    final removed = inboxNotifications[idx];
    inboxNotifications = [
      for (final n in inboxNotifications)
        if (n.id != notificationId) n,
    ];
    _dismissedNotificationIds.add(notificationId);
    notifyListeners();
    await _persistDismissedNotifications();
    await repo.deleteNotification(notificationId);
    return (item: removed, index: idx);
  }

  Future<void> restoreNotification(AppNotificationItem item, int index) async {
    _dismissedNotificationIds.remove(item.id);
    if (!inboxNotifications.any((n) => n.id == item.id)) {
      final next = List<AppNotificationItem>.of(inboxNotifications);
      final target = index.clamp(0, next.length);
      next.insert(target, item);
      inboxNotifications = next;
    }
    notifyListeners();
    await _persistDismissedNotifications();
  }

  Future<List<AppNotificationItem>> clearAllNotifications() async {
    if (inboxNotifications.isEmpty) return const [];
    final snapshot = List<AppNotificationItem>.of(inboxNotifications);
    for (final n in snapshot) {
      _dismissedNotificationIds.add(n.id);
    }
    inboxNotifications = [];
    notifyListeners();
    await _persistDismissedNotifications();
    await repo.clearAllNotifications();
    return snapshot;
  }

  Future<void> restoreAllNotifications(
    List<AppNotificationItem> snapshot,
  ) async {
    for (final n in snapshot) {
      _dismissedNotificationIds.remove(n.id);
    }
    inboxNotifications = List<AppNotificationItem>.of(snapshot);
    notifyListeners();
    await _persistDismissedNotifications();
  }

  Future<void> markNotificationRead(String notificationId) async {
    var changed = false;
    inboxNotifications = [
      for (final n in inboxNotifications)
        if (n.id == notificationId && !n.isRead) ...[
          (() {
            changed = true;
            return n.copyWith(isRead: true);
          })(),
        ] else
          n,
    ];
    if (changed) {
      notifyListeners();
      await repo.markNotificationRead(notificationId);
    }
  }

  Future<void> markAllNotificationsRead() async {
    if (unreadNotificationCount == 0) return;
    inboxNotifications = [
      for (final n in inboxNotifications) n.copyWith(isRead: true),
    ];
    notifyListeners();
    await repo.markAllNotificationsRead();
  }

  Future<void> updateNotificationPreferences({
    bool? groupReminders,
    bool? appUpdates,
    bool? campaigns,
  }) async {
    final next = notificationPrefs.copyWith(
      groupReminders: groupReminders,
      appUpdates: appUpdates,
      campaigns: campaigns,
    );
    notificationPrefs = next;
    remindersEnabled = next.groupReminders;
    await prefs.setBool(PrefKeys.prefGroupReminders, next.groupReminders);
    await prefs.setBool(PrefKeys.prefAppUpdates, next.appUpdates);
    await prefs.setBool(PrefKeys.prefCampaigns, next.campaigns);
    await prefs.setBool(PrefKeys.remindersEnabled, next.groupReminders);
    await repo.saveNotificationPreferences(next);
    await pushService.syncTopicPreferences(next);
    if (!next.groupReminders) {
      await notifications.cancelAll();
    }
    notifyListeners();
  }

  void handleNotificationRoute(String route) {
    final normalized = route.trim().toLowerCase();
    switch (normalized) {
      case 'discover':
        goTab(0);
      case 'groups':
        goTab(1);
      case 'my_apps':
      case 'myapps':
        goTab(2);
      case 'profile':
        goTab(3);
      case 'update':
        updateBannerDismissed = false;
        notifyListeners();
        final url = versionConfig?.updateUrl.trim() ?? '';
        if (url.startsWith('https://')) {
          linkLauncher.openUrl(url);
        }
      default:
        goTab(0);
    }
  }

  void _onForegroundPush(PushMessageEvent event) {
    final item = AppNotificationItem(
      id: 'fg-${clock.now().millisecondsSinceEpoch}',
      channel: event.channel,
      title: event.title,
      body: event.body,
      route: event.route,
      createdAt: clock.now(),
      isRead: false,
      data: event.data,
    );
    inboxNotifications = [item, ...inboxNotifications];
    notifyListeners();
  }

  Future<void> _registerPushTokenSafe(String token) async {
    if (!isSignedIn || token.trim().isEmpty) return;
    final platform = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
        ? 'ios'
        : 'android';
    await repo.registerPushToken(
      token: token,
      platform: platform,
      appVersion: AppConfig.appVersion,
    );
  }

  @override
  void dispose() {
    pushService.dispose();
    super.dispose();
  }
}
