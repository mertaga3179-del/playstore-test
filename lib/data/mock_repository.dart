import '../core/economy/app_economy.dart';
import '../core/services/clock.dart';
import '../core/services/escrow_engine.dart';
import '../models/models.dart';
import 'repository.dart';

/// Bellekte çalışan sahte veri kaynağı (Aşama 1).
class MockRepository implements Repository {
  MockRepository({required this.clock, this.versionConfig})
      : engine = EscrowEngine(clock) {
    _pool.addAll(_seedPool());
    _discover.addAll(_seedDiscoverItems());
    final own = _seedOwn();
    _mine.add(own);
    _testers[own.id] = _seedTesters(own.reward);
    _groups.addAll(_seedGroups(_pool));
    _notifications.addAll(_seedNotifications());
  }

  @override
  final Clock clock;
  final EscrowEngine engine;

  final List<Listing> _pool = [];
  final List<DiscoverItem> _discover = [];
  final List<Listing> _mine = [];
  final List<BetaGroup> _groups = [];
  final List<AppNotificationItem> _notifications = [];
  final Map<String, List<Tester>> _testers = {};
  final Map<String, ActiveTest> _active = {};
  final Map<String, ContentReport> _reports = {};
  NotificationPreferences _notificationPrefs = const NotificationPreferences();
  final AppVersionConfig? versionConfig;
  Wallet _wallet = Wallet();

  @override
  Future<List<Listing>> fetchPool() async => List.of(_pool);

  @override
  Future<List<DiscoverItem>> fetchDiscoverItems() async => List.of(_discover);

  @override
  Future<List<Listing>> fetchMyListings() async => List.of(_mine);

  @override
  Future<void> addMyListing(Listing listing) async {
    _mine.add(listing);
    _testers[listing.id] = [];
  }

  @override
  Future<void> setMyListingPaused(String listingId,
      {required bool paused}) async {
    for (final l in _mine) {
      if (l.id == listingId) {
        l.isPaused = paused;
      }
    }
  }

  @override
  Future<List<BetaGroup>> fetchGroups() async => List.of(_groups);

  @override
  Future<BetaGroup?> joinGroup(String groupId, Listing myListing) async {
    for (final g in _groups) {
      if (g.id != groupId) continue;
      if (!g.isOpen) return null;
      if (g.members.any((m) => m.listingId == myListing.id)) return g;
      g.members.add(
        GroupMemberApp(
          listingId: myListing.id,
          appName: myListing.name,
          categoryKey: myListing.categoryKey,
          iconIndex: myListing.iconIndex,
          colorIndex: myListing.colorIndex,
          iconUrl: myListing.iconUrl,
          iconAssetPath: myListing.iconAssetPath,
          iconBytes: myListing.iconBytes,
          joinedByMe: true,
        ),
      );
      if (g.filledCount >= g.targetSlots) {
        g.status = BetaGroupStatus.active;
      }
      return g;
    }
    return null;
  }

  @override
  Future<List<Tester>> fetchTesters(String listingId) async =>
      _testers[listingId] ?? [];

  @override
  Future<void> saveTester(String listingId, Tester tester) async {
    final list = _testers.putIfAbsent(listingId, () => []);
    final i = list.indexWhere((t) => t.id == tester.id);
    if (i >= 0) {
      list[i] = tester;
    } else {
      list.add(tester);
    }
  }

  @override
  Future<List<EscrowEvent>> reviewTesterSubmission(
    String listingId,
    Tester tester, {
    required bool approve,
  }) async {
    final events = <EscrowEvent>[];
    final session = tester.escrowSession;
    final cp = tester.pendingCheckpoint;
    if (session != null && cp != null) {
      events.addAll(
        approve
            ? engine.approveSubmission(session, cp)
            : engine.objectSubmission(session, cp),
      );
    }
    tester.flagged = false;
    tester.flagReasonKey = null;
    tester.verificationDecision =
        approve ? VerificationDecision.passed : VerificationDecision.rejected;
    tester.status = approve ? TesterStatus.active : TesterStatus.eliminated;
    await saveTester(listingId, tester);
    return events;
  }

  @override
  Future<List<ActiveTest>> fetchActiveTests() async => _active.values.toList();

  @override
  Future<ActiveTest> joinListing(Listing listing) async {
    final session = engine.join(id: listing.id, reward: listing.reward);
    final test = ActiveTest(listing: listing, session: session);
    _active[listing.id] = test;
    return test;
  }

  @override
  Future<SubmitResult> submitCheckpoint(
      ActiveTest test, int checkpoint, CheckinEntry entry) async {
    final result = engine.submitCheckpoint(test.session, checkpoint);
    if (result.accepted) test.done[checkpoint] = entry;
    return result;
  }

  @override
  Future<List<EscrowEvent>> leaveTest(ActiveTest test) async =>
      engine.leaveEarly(test.session);

  @override
  Future<List<EscrowEvent>> tick() async {
    final events = <EscrowEvent>[];
    for (final t in _active.values) {
      events.addAll(engine.advance(t.session));
    }
    return events;
  }

  @override
  Future<Wallet> fetchWallet() async => _wallet;

  @override
  Future<void> saveWallet(Wallet wallet) async {
    _wallet = wallet;
  }

  @override
  Future<void> resetLocalData() async {
    _active.clear();
    _reports.clear();
    _pool
      ..clear()
      ..addAll(_seedPool());
    _discover
      ..clear()
      ..addAll(_seedDiscoverItems());
    _mine.clear();
    _testers.clear();
    _groups
      ..clear()
      ..addAll(_seedGroups(_pool));
    final own = _seedOwn();
    _mine.add(own);
    _testers[own.id] = _seedTesters(own.reward);
    _wallet = Wallet();
  }

  @override
  Future<ReportResult> submitReport(ContentReport report) async {
    if (_reports.containsKey(report.dedupeKey)) {
      return ReportResult.duplicate;
    }
    _reports[report.dedupeKey] = report;
    return ReportResult.submitted;
  }

  static List<DiscoverItem> _seedDiscoverItems() => [
        DiscoverItem(
          id: 'd1',
          name: 'Google Görevler',
          developer: 'Google LLC',
          categoryKey: 'cat.productivity',
          description: const {
            'tr':
                'Günlük yapılacaklar listelerini, hatırlatmaları ve Google Takvim görevlerini sade biçimde yönet.',
            'en':
                'Manage daily to-do lists, reminders, and Google Calendar tasks cleanly.',
          },
          playStoreUrl:
              'https://play.google.com/store/apps/details?id=com.google.android.apps.tasks',
          iconUrl:
              'https://play-lh.googleusercontent.com/CHgl9nsIJn7g-QeUk-08KGHk0baiEsK3buBTVnOpatdFfF5HFzgbiGliR1lt8jRv29sYJQ0HQlDmlz544oMdDQ=s0-br30',
          remainingSlots: 8,
          totalSlots: 10,
        ),
        DiscoverItem(
          id: 'd2',
          name: 'Google Keep',
          developer: 'Google LLC',
          categoryKey: 'cat.productivity',
          description: const {
            'tr':
                'Hızlı notlar, sesli kayıtlar ve renkli kontrol listeleriyle fikirlerini anında yakala.',
            'en':
                'Capture ideas quickly with notes, voice memos, and color-coded checklists.',
          },
          playStoreUrl:
              'https://play.google.com/store/apps/details?id=com.google.android.keep',
          iconUrl:
              'https://play-lh.googleusercontent.com/0AM0MfDO-MWUAKwg8vpbftm7GqvEW1JfLGHCgwsgIemF6hMW61XOVnnNDHCGeRMiYZtVaxV2M-AYoP_zMoJt6w=s0-br30',
          remainingSlots: 5,
          totalSlots: 8,
        ),
        DiscoverItem(
          id: 'd3',
          name: 'Hesap Makinesi',
          developer: 'Google LLC',
          categoryKey: 'cat.tools',
          description: const {
            'tr':
                'Temel ve bilimsel hesaplamaları akıcı, sade ve hızlı bir arayüzde gerçekleştir.',
            'en':
                'Perform everyday and scientific calculations in a fast, clean interface.',
          },
          playStoreUrl:
              'https://play.google.com/store/apps/details?id=com.google.android.calculator',
          iconUrl:
              'https://play-lh.googleusercontent.com/VBPoo5bxW4MYDd6pZLZ6W8XqyvubpatbvF55sYJaIzDqyMg2GK_tg3Nopo2rHAXc8NJMKPyL7RI8zoP_J6r8tmY=s0-br30',
          remainingSlots: 11,
          totalSlots: 12,
        ),
        DiscoverItem(
          id: 'd4',
          name: 'Files by Google',
          developer: 'Google LLC',
          categoryKey: 'cat.tools',
          description: const {
            'tr':
                'Depolama alanını güvenle temizle, dosyalarını hızlıca bul ve çevrimdışı paylaş.',
            'en':
                'Clean up storage safely, find files faster, and share offline.',
          },
          playStoreUrl:
              'https://play.google.com/store/apps/details?id=com.google.android.apps.nbu.files',
          iconUrl:
              'https://play-lh.googleusercontent.com/cjyFg0ABFwOFdLf1GsCGRvOoAANqCnIsFCgwGe8g-FPVaQ5STxoqZAKQOph44Hlx-gO0GMx8AZC9AY1VUBiO=s0-br30',
          remainingSlots: 3,
          totalSlots: 6,
        ),
        DiscoverItem(
          id: 'd5',
          name: 'Wikipedia',
          developer: 'Wikimedia Foundation',
          categoryKey: 'cat.education',
          description: const {
            'tr':
                'Milyonlarca açık kaynaklı maddeye reklamsız ve düzenli biçimde eriş.',
            'en':
                'Explore millions of free encyclopedia articles ad-free in a clean reader.',
          },
          playStoreUrl:
              'https://play.google.com/store/apps/details?id=org.wikipedia',
          iconUrl:
              'https://play-lh.googleusercontent.com/qurdJcCdD7Z62t_F84epGg4YoKgjVPapiqLNUKI3__O3vvHHF20SRcWkN3OKLZQFF6C_EPxHD7aAj8uHox_JwVo=s0-br30',
          remainingSlots: 6,
          totalSlots: 8,
        ),
        DiscoverItem(
          id: 'd6',
          name: 'VLC for Android',
          developer: 'Videolabs',
          categoryKey: 'cat.tools',
          description: const {
            'tr':
                'Tüm video ve ses formatlarını destekleyen hızlı, ücretsiz ve açık kaynaklı oynatıcı.',
            'en':
                'Fast, free, open-source media player supporting virtually every audio and video format.',
          },
          playStoreUrl:
              'https://play.google.com/store/apps/details?id=org.videolan.vlc',
          iconUrl:
              'https://play-lh.googleusercontent.com/BG5YwziGHjh0wvWg6VO9c3iprYa3vFww1CnNqPvFszUVxcY4yB29dy7t2jsLwwI4jAqX08_--12FmMxgNG1JFg=s0-br30',
          remainingSlots: 9,
          totalSlots: 10,
        ),
      ];

  static List<Listing> _seedPool() => [
        _l('l1', 'Bütçem', 'Aksoy Yazılım', 'cat.finance',
            AppEconomy.discoverRewardPoints,
            VerificationMode.screenshotOcr, 2, AppEconomy.discoverDefaultSlots, 12.4,
            'Aylık gelir-gider takibi yapan sade bir bütçe aracı.',
            'A simple monthly income and expense tracker.'),
        _l('l2', 'FitSayaç', 'Demir Lab', 'cat.health',
            AppEconomy.discoverRewardPoints,
            VerificationMode.sdkCode, 1, AppEconomy.discoverDefaultSlots, 28.1,
            'Adım ve antrenman kaydı. Bildirim ve arka plan senkronu test edilecek.',
            'Step and workout log. Notifications and background sync need testing.'),
        _l('l3', 'Kelime Avı', 'Oyun Atölyesi', 'cat.games',
            AppEconomy.discoverRewardPoints,
            VerificationMode.screenshotOcr, AppEconomy.discoverDefaultSlots,
            AppEconomy.discoverDefaultSlots, 46.0,
            'Kelime bulmaca oyunu. Düşük bellekli cihazlarda donma kontrolü isteniyor.',
            'Word puzzle game. Freeze checks on low-memory devices are requested.'),
        _l('l4', 'Rota Defteri', 'Kuzey Harita', 'cat.travel',
            AppEconomy.discoverRewardPoints,
            VerificationMode.sdkCode, 3, AppEconomy.discoverDefaultSlots, 33.7,
            'Gezi notları ve çevrimdışı rota listeleri.',
            'Trip notes and offline route lists.'),
        _l('l5', 'PDF Kutusu', 'Sade Araçlar', 'cat.tools',
            AppEconomy.discoverRewardPoints,
            VerificationMode.screenshotOcr, 1, AppEconomy.discoverDefaultSlots, 9.8,
            'PDF birleştirme ve bölme. Büyük dosyalarda çökme geri bildirimi aranıyor.',
            'PDF merge and split. Crash feedback on large files is wanted.'),
        _l('l6', 'Hava Panosu', 'Bulut Stüdyo', 'cat.tools',
            AppEconomy.discoverRewardPoints,
            VerificationMode.sdkCode, 2, AppEconomy.discoverDefaultSlots, 7.2,
            'Widget odaklı sade hava durumu uygulaması.',
            'Minimal weather app focused on home screen widgets.'),
        _l('l7', 'Odak Zamanlayıcı', 'Pomo Works', 'cat.productivity',
            AppEconomy.discoverRewardPoints,
            VerificationMode.screenshotOcr, 0, AppEconomy.discoverDefaultSlots, 14.5,
            'Pomodoro zamanlayıcı. Ekran kilidi ve bildirim davranışı test edilecek.',
            'Pomodoro timer. Lock screen and notification behavior need testing.'),
        _l('l8', 'Fatura Takip', 'Aksoy Yazılım', 'cat.finance',
            AppEconomy.discoverRewardPoints,
            VerificationMode.sdkCode, 3, AppEconomy.discoverDefaultSlots, 18.9,
            'Fatura son ödeme hatırlatıcıları.',
            'Reminders for bill due dates.'),
      ];

  static Listing _l(
    String id,
    String name,
    String dev,
    String cat,
    int reward,
    VerificationMode mode,
    int filled,
    int total,
    double mb,
    String tr,
    String en,
  ) {
    final slug = name
        .toLowerCase()
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    return Listing(
      id: id,
      name: name,
      developer: dev,
      description: {'tr': tr, 'en': en},
      categoryKey: cat,
      reward: reward,
      verificationMode: mode,
      filledSlots: filled,
      totalSlots: total,
      sizeMb: mb,
      groupUrl: 'https://groups.google.com/g/$slug-beta',
      playUrl: 'https://play.google.com/apps/testing/com.example.$slug',
    );
  }

  static Listing _seedOwn() => Listing(
        id: 'own-1',
        name: 'Not Defteri Lite',
        developer: 'Deniz Kaya',
        description: const {
          'tr': 'Hızlı not alma uygulaması.',
          'en': 'Quick note-taking app.',
        },
        categoryKey: 'cat.productivity',
        reward: AppEconomy.groupEntryTotalPoints,
        verificationMode: VerificationMode.screenshotOcr,
        filledSlots: 12,
        totalSlots: AppEconomy.groupTotalSeats,
        sizeMb: 10.2,
        groupUrl: 'https://groups.google.com/g/notdefterilite-beta',
        playUrl: 'https://play.google.com/apps/testing/com.example.notdefterilite',
        isOwn: true,
        publishMode: ListingPublishMode.group,
        groupDay: 6,
      );

  List<Tester> _seedTesters(int reward) {
    final feedbackSamples = <int, String>{
      0: 'Ana sayfa hızlı açılıyor, not ekleme akışı sorunsuz.',
      1: 'Koyu temada başlık kontrastı gayet net görünüyor.',
      3: 'Bildirim izni sorulduktan sonra liste biraz geç yenilendi.',
      6: 'Arama kutusu ve kategori filtreleri akıcı çalışıyor.',
      11: 'İlk 6 günlük kontroller sorunsuz ilerledi, çökme yaşanmadı.',
    };
    final out = <Tester>[];
    final now = clock.now();
    for (var i = 0; i < AppEconomy.groupActiveSeats; i++) {
      final participantId = 'participant-${i + 1}';
      var status = TesterStatus.active;
      var flagged = false;
      String? reason;
      VerificationDecision? decision = VerificationDecision.passed;
      String? dHash;
      int? pendingCp;
      EscrowSession? session;
      // Grup Gün 6/14 aşamasında: hiçbir katılımcı 6/14 değerini aşmaz.
      var days = (i % 3 == 0) ? 5 : 6;
      var crash = i == 3 ? CrashReport.freeze : CrashReport.none;
      if (i == 3 || i == 7) {
        status = TesterStatus.delayed;
        decision = VerificationDecision.passed;
        days = 4;
      }
      if (i == 10) {
        status = TesterStatus.eliminated;
        days = 3;
      }
      if (i == 5 || i == 8) {
        flagged = true;
        reason = i == 5
            ? VerificationReasonCode.ocrLowText.l10nKey
            : VerificationReasonCode.nearDuplicateImage.l10nKey;
        decision = VerificationDecision.suspicious;
        dHash = i == 5 ? '8f4c2a91e0b73d52' : '4a91c30f7b2e6d18';
        pendingCp = 4;
        days = 4;
        session = _seedPendingSession(participantId, reward, now, pendingCp);
      }
      out.add(Tester(
        id: participantId,
        status: status,
        flagged: flagged,
        flagReasonKey: reason,
        verificationDecision: decision,
        dHash: dHash,
        pendingCheckpoint: pendingCp,
        escrowSession: session,
        completedDays: days,
        feedbackNote: feedbackSamples[i],
        crashNote: crash,
      ));
    }
    return out;
  }

  static List<BetaGroup> _seedGroups(List<Listing> pool) {
    final openMembers = <GroupMemberApp>[
      for (final i in [0, 1, 3, 4, 5])
        GroupMemberApp(
          listingId: pool[i].id,
          appName: pool[i].name,
          categoryKey: pool[i].categoryKey,
        ),
    ];

    const extraNames = [
      ('g2-1', 'Günlük Plan', 'cat.productivity'),
      ('g2-2', 'Su Takip', 'cat.health'),
      ('g2-3', 'Kasa Asistan', 'cat.finance'),
      ('g2-4', 'Kelime Kartları', 'cat.education'),
      ('g2-5', 'Sade Sayaç', 'cat.tools'),
      ('g2-6', 'Yürüyüş Rotam', 'cat.travel'),
      ('g2-7', 'Bulmaca Evi', 'cat.games'),
      ('g2-8', 'Ders Programım', 'cat.education'),
    ];
    final activeMembers = <GroupMemberApp>[
      for (final l in pool)
        GroupMemberApp(
          listingId: l.id,
          appName: l.name,
          categoryKey: l.categoryKey,
        ),
      for (final (id, name, cat) in extraNames)
        GroupMemberApp(
          listingId: id,
          appName: name,
          categoryKey: cat,
        ),
    ];

    return [
      BetaGroup(
        id: 'group-1',
        number: 1,
        status: BetaGroupStatus.open,
        targetSlots: AppEconomy.groupTotalSeats,
        minActiveTarget: AppEconomy.groupActiveSeats,
        currentDay: 1,
        totalDays: AppEconomy.groupDurationDays,
        members: openMembers,
      ),
      BetaGroup(
        id: 'group-2',
        number: 2,
        status: BetaGroupStatus.active,
        targetSlots: AppEconomy.groupTotalSeats,
        minActiveTarget: AppEconomy.groupActiveSeats,
        currentDay: 6,
        totalDays: AppEconomy.groupDurationDays,
        members: activeMembers,
      ),
    ];
  }

  EscrowSession _seedPendingSession(
      String id, int reward, DateTime now, int cp) {
    final slices = EscrowEngine.distribute(reward);
    final joinedAt = now.subtract(Duration(days: cp - 1, hours: 2));
    final s = EscrowSession(
      id: id,
      reward: reward,
      joinedAt: joinedAt,
      slices: slices,
    )
      ..evaluatedAt = now
      ..state = EscrowState.activeWait
      ..released = slices[1]!
      ..lockedRemaining = reward - slices[1]!;
    s.submissions[1] = Submission(
      checkpoint: 1,
      submittedAt: joinedAt.add(const Duration(hours: 1)),
      points: slices[1]!,
      status: SubmissionStatus.approved,
    );
    s.submissions[cp] = Submission(
      checkpoint: cp,
      submittedAt: now.subtract(const Duration(hours: 2)),
      points: slices[cp]!,
      status: SubmissionStatus.pendingReview,
    );
    return s;
  }

  @override
  Future<List<AppNotificationItem>> fetchNotifications() async =>
      List.of(_notifications);

  @override
  Future<void> markNotificationRead(String notificationId) async {
    for (var i = 0; i < _notifications.length; i++) {
      if (_notifications[i].id == notificationId) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
  }

  @override
  Future<void> markAllNotificationsRead() async {
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
  }

  @override
  Future<NotificationPreferences> fetchNotificationPreferences() async =>
      _notificationPrefs;

  @override
  Future<void> saveNotificationPreferences(
      NotificationPreferences prefs) async {
    _notificationPrefs = prefs;
  }

  @override
  Future<void> registerPushToken({
    required String token,
    required String platform,
    required String appVersion,
  }) async {
    // Demo modunda sunucuya gönderilmez.
  }

  @override
  Future<AppVersionConfig?> fetchAppVersionConfig() async => versionConfig;

  List<AppNotificationItem> _seedNotifications() {
    final now = clock.now();
    return [
      AppNotificationItem(
        id: 'demo-n1',
        channel: NotificationChannel.group,
        title: 'Grup #01 katılımcı bekliyor',
        body:
            '5/16 geliştirici katıldı. 16 kişi tamamlandığında 14 günlük kapalı beta başlar.',
        route: 'groups',
        createdAt: now.subtract(const Duration(minutes: 35)),
        isRead: false,
      ),
      AppNotificationItem(
        id: 'demo-n2',
        channel: NotificationChannel.campaign,
        title: 'Keşfet günlük limitin hazır',
        body:
            'Bugün en fazla ${AppEconomy.discoverDailyLimit} uygulamayı deneyerek +${AppEconomy.discoverRewardPoints} Puan kazanabilirsin.',
        route: 'discover',
        createdAt: now.subtract(const Duration(hours: 3)),
        isRead: false,
      ),
      AppNotificationItem(
        id: 'demo-n3',
        channel: NotificationChannel.update,
        title: 'BetaKilit v0.1.0 hazır',
        body:
            'Yeni bildirim kutusu, 3 kanal tercihi ve geliştirilmiş 30 sn süre ölçümü eklendi.',
        route: 'my_apps',
        createdAt: now.subtract(const Duration(days: 1)),
        isRead: true,
      ),
    ];
  }
}
