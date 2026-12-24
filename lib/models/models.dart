import 'dart:typed_data';

import '../core/economy/app_economy.dart';
import '../core/services/escrow_engine.dart';
import '../core/verification/verification_decision_engine.dart';

export '../core/services/escrow_engine.dart'
    show kCheckpoints, kCheckpointPercent, ListingTier, ForfeitReason;
export '../core/verification/verification_decision_engine.dart'
    show VerificationDecision, VerificationReasonCode, VerificationReasonCodeL10n;

enum AppLang {
  tr('tr'),
  en('en');

  const AppLang(this.code);
  final String code;
}

enum AppLangPreference {
  system('system'),
  tr('tr'),
  en('en');

  const AppLangPreference(this.code);
  final String code;
}

enum VerificationMode { screenshotOcr, sdkCode }

enum TestStatus { active, completed, eliminated, left }

enum CheckpointState { done, upcoming, open, delayed, missed }

enum CrashReport { none, crash, freeze }

enum TesterStatus { active, delayed, eliminated }

/// Bir kontrol gününe düşen puan (motor ile aynı dağılım).
int pointsFor(int reward, int checkpoint) =>
    EscrowEngine.distribute(reward)[checkpoint]!;

enum ListingPublishMode { discover, group }

enum GroupJoinResult {
  joined,
  insufficientPoints,
  groupClosed,
  alreadyJoined,
  reputationRestricted,
}

class Listing {
  Listing({
    required this.id,
    required this.name,
    required this.developer,
    required this.description,
    required this.categoryKey,
    required this.reward,
    required this.verificationMode,
    required this.filledSlots,
    required this.totalSlots,
    required this.sizeMb,
    required this.groupUrl,
    required this.playUrl,
    this.isOwn = false,
    this.tier = ListingTier.free,
    this.iconIndex,
    this.colorIndex,
    this.iconUrl,
    this.iconAssetPath,
    this.iconBytes,
    this.isPaused = false,
    this.publishMode = ListingPublishMode.group,
    this.groupDay = 1,
    this.testInstructions,
  });

  final String id;
  final String name;
  final String developer;
  final Map<String, String> description;
  final String categoryKey;
  final int reward;
  final VerificationMode verificationMode;
  int filledSlots;
  final int totalSlots;
  final double sizeMb;
  final String groupUrl;
  final String playUrl;
  final bool isOwn;
  final ListingTier tier;
  final int? iconIndex;
  final int? colorIndex;
  final String? iconUrl;
  final String? iconAssetPath;
  final Uint8List? iconBytes;
  bool isPaused;
  final ListingPublishMode publishMode;
  int groupDay;
  final String? testInstructions;

  bool get hasFreeSlot => filledSlots < totalSlots;

  bool get isLowTextCategory => categoryKey == 'cat.games';

  String descriptionFor(AppLang lang) =>
      description[lang.code] ?? description.values.first;
}

/// Kontrol kaydı. Görselin tamamı kalıcı saklanmaz; yalnızca 64-bit [dHash]
/// ve kısa doğrulama kararı tutulur.
class CheckinEntry {
  const CheckinEntry({
    required this.day,
    required this.crash,
    required this.feedback,
    this.usedApp = true,
    this.dHash,
    this.verificationDecision,
    this.reasonCode,
  });

  final int day;
  final CrashReport crash;
  final String feedback;
  final bool usedApp;
  final String? dHash;
  final VerificationDecision? verificationDecision;
  final VerificationReasonCode? reasonCode;
}

/// Arayüz için [EscrowSession] üzerine ince bir görünüm. Puan/durum kuralları
/// yalnızca motorda yaşar.
class ActiveTest {
  ActiveTest({required this.listing, required this.session});

  final Listing listing;
  final EscrowSession session;
  String? sessionCode;
  final Map<int, CheckinEntry> done = {};

  String get id => listing.id;

  /// Katılımdan bu yana geçen simüle gün (katılım günü = 1).
  int get day => session.evaluatedAt.difference(session.joinedAt).inDays + 1;

  bool get extensionUsed => session.graceUsed;
  int get earned => session.released;
  int get lockedLeft => session.lockedRemaining;
  int get pendingReview => session.pendingReviewPoints;
  int? get nextCheckpoint => session.nextCheckpoint;

  /// Oturumdaki önceki kontrollerin dHash özetleri (tekrar görsel kontrolü için).
  List<String> get previousHashes => [
        for (final cp in kCheckpoints)
          if (done[cp]?.dHash != null) done[cp]!.dHash!,
      ];

  TestStatus get status {
    switch (session.state) {
      case EscrowState.completed:
        return TestStatus.completed;
      case EscrowState.forfeited:
        return session.forfeitReason == ForfeitReason.leftEarly
            ? TestStatus.left
            : TestStatus.eliminated;
      default:
        return TestStatus.active;
    }
  }

  CheckpointState stateOf(int cp) {
    switch (session.phaseOf(cp)) {
      case CheckpointPhase.done:
        return CheckpointState.done;
      case CheckpointPhase.upcoming:
        return CheckpointState.upcoming;
      case CheckpointPhase.open:
        return CheckpointState.open;
      case CheckpointPhase.grace:
        return CheckpointState.delayed;
      case CheckpointPhase.missed:
        return CheckpointState.missed;
    }
  }

  bool get isDelayed => session.state == EscrowState.gracePeriod;
}

class Tester {
  Tester({
    required this.id,
    required this.status,
    this.flagged = false,
    this.flagReasonKey,
    this.verificationDecision,
    this.dHash,
    this.pendingCheckpoint,
    this.escrowSession,
    this.completedDays = 1,
    this.feedbackNote,
    this.crashNote = CrashReport.none,
  });

  final String id;
  TesterStatus status;
  bool flagged;
  String? flagReasonKey;
  VerificationDecision? verificationDecision;
  String? dHash;
  int? pendingCheckpoint;
  EscrowSession? escrowSession;
  int completedDays;
  String? feedbackNote;
  CrashReport crashNote;
}

enum BetaGroupStatus { open, setup, active, completed }

class GroupMemberApp {
  const GroupMemberApp({
    required this.listingId,
    required this.appName,
    required this.categoryKey,
    this.iconIndex,
    this.colorIndex,
    this.iconUrl,
    this.iconAssetPath,
    this.iconBytes,
    this.joinedByMe = false,
    this.testInstructions,
  });

  final String listingId;
  final String appName;
  final String categoryKey;
  final int? iconIndex;
  final int? colorIndex;
  final String? iconUrl;
  final String? iconAssetPath;
  final Uint8List? iconBytes;
  final bool joinedByMe;
  final String? testInstructions;
}

class BetaGroup {
  BetaGroup({
    required this.id,
    required this.number,
    required this.status,
    required this.targetSlots,
    required this.minActiveTarget,
    required this.currentDay,
    required this.totalDays,
    required List<GroupMemberApp> members,
  }) : members = List.of(members);

  final String id;
  final int number;
  BetaGroupStatus status;
  final int targetSlots;
  final int minActiveTarget;
  int currentDay;
  final int totalDays;
  final List<GroupMemberApp> members;

  int get filledCount => members.length;
  int get emptyCount => (targetSlots - members.length).clamp(0, targetSlots);
  bool get isOpen =>
      status == BetaGroupStatus.open && filledCount < targetSlots;
  bool get hasMyApp => members.any((m) => m.joinedByMe);

  String codeLabel(AppLang lang) =>
      '${lang == AppLang.tr ? 'Grup' : 'Group'} #${number.toString().padLeft(2, '0')}';
}

class Wallet {
  Wallet({
    this.available = AppEconomy.startingPoints,
    this.locked = 0,
    int? trust,
    this.reputation = AppEconomy.startingReputation,
  }) : trustScore = trust;

  int available;
  int locked;

  /// İlk doğrulanmış işlem gerçekleşene kadar `null` (arayüzde "Yeni" gösterilir).
  int? trustScore;

  /// Gelişmiş grup kuralları Güven Puanı (GP · başlangıç 100).
  int reputation;

  bool get hasTrustScore => trustScore != null;

  /// Politika kontrolleri için etkin güven skoru (yeni hesaplar standart erişim alır).
  int get trust => trustScore ?? 80;
  set trust(int value) => trustScore = value;
}

enum ReportTargetType { listing, feedback, user }

enum ReportReason { spam, inappropriateFeedback, harmfulOrFake, other }

enum ReportResult { submitted, duplicate, failed }

class ContentReport {
  const ContentReport({
    required this.reporterId,
    required this.targetType,
    required this.targetId,
    required this.reason,
    this.details = '',
  });

  final String reporterId;
  final ReportTargetType targetType;
  final String targetId;
  final ReportReason reason;
  final String details;

  String get dedupeKey => '$reporterId:${targetType.name}:$targetId';
}

enum DiscoverProgressStatus { fresh, inProgress, completed }

enum DiscoverClaimResult {
  claimed,
  alreadyCompleted,
  dailyLimitReached,
  stepsIncomplete,
  invalidRating,
  feedbackTooShort,
}

/// Keşfet sekmesindeki Play Store'da yayındaki uygulama kaydı (+15 Puan hızlı test).
class DiscoverItem {
  DiscoverItem({
    required this.id,
    required this.name,
    required this.developer,
    required this.categoryKey,
    required this.description,
    required this.playStoreUrl,
    required this.remainingSlots,
    required this.totalSlots,
    this.rewardPoints = AppEconomy.discoverRewardPoints,
    this.iconIndex,
    this.colorIndex,
    this.iconUrl,
    this.iconAssetPath,
    this.iconBytes,
    this.isOwn = false,
    this.testInstructions,
  });

  final String id;
  final String name;
  final String developer;
  final String categoryKey;
  final Map<String, String> description;
  final String playStoreUrl;
  int remainingSlots;
  final int totalSlots;
  final int rewardPoints;
  final int? iconIndex;
  final int? colorIndex;
  final String? iconUrl;
  final String? iconAssetPath;
  final Uint8List? iconBytes;
  final bool isOwn;
  final String? testInstructions;

  bool get hasFreeSlot => remainingSlots > 0;

  bool get hasExternalLink {
    final u = playStoreUrl.trim().toLowerCase();
    return (u.startsWith('https://play.google.com/') ||
            u.startsWith('market://')) &&
        !u.contains('com.example.');
  }

  /// Play Store bağlantısındaki `id` paket adını çıkarır (ör. `com.google.android.apps.tasks`).
  String? get packageId {
    final uri = Uri.tryParse(playStoreUrl.trim());
    final id = uri?.queryParameters['id']?.trim();
    if (id == null || id.isEmpty || id.startsWith('com.example.')) {
      return null;
    }
    return id;
  }

  String descriptionFor(AppLang lang) =>
      description[lang.code] ?? description.values.first;
}

/// Kullanıcının bir Keşfet uygulamasındaki 3 adımlı test ilerlemesi.
class DiscoverProgress {
  DiscoverProgress({
    required this.itemId,
    this.installDone = false,
    this.awaitingInstallReturn = false,
    this.openedAtUtc,
    this.pausedAtUtc,
    this.exploredSeconds = 0,
    this.earlyReturnCount = 0,
    this.exploreDone = false,
    this.reviewOpened = false,
    this.completed = false,
    this.completedAtUtc,
    this.rating = 0,
    this.feedback = '',
  });

  final String itemId;
  bool installDone;
  bool awaitingInstallReturn;
  DateTime? openedAtUtc;
  DateTime? pausedAtUtc;
  int exploredSeconds;
  int earlyReturnCount;
  bool exploreDone;
  bool reviewOpened;
  bool completed;
  DateTime? completedAtUtc;
  int rating;
  String feedback;

  int get completedStepsCount {
    if (completed) return 3;
    if (exploreDone) return 2;
    if (installDone) return 1;
    return 0;
  }

  DiscoverProgressStatus get status {
    if (completed) return DiscoverProgressStatus.completed;
    if (installDone ||
        awaitingInstallReturn ||
        exploreDone ||
        exploredSeconds > 0 ||
        openedAtUtc != null ||
        pausedAtUtc != null) {
      return DiscoverProgressStatus.inProgress;
    }
    return DiscoverProgressStatus.fresh;
  }
}

/// Bildirim kanalı (FCM + uygulama içi zil kutusu + tercih anahtarları).
enum NotificationChannel {
  group,
  update,
  campaign;

  static NotificationChannel fromWire(String raw) => switch (raw.trim().toLowerCase()) {
        'update' => NotificationChannel.update,
        'campaign' => NotificationChannel.campaign,
        _ => NotificationChannel.group,
      };
}

/// Uygulama içi zil kutusundaki tek bildirim kaydı (`public.notifications`).
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.channel,
    required this.title,
    required this.body,
    required this.route,
    required this.createdAt,
    this.isRead = false,
    this.data = const {},
  });

  final String id;
  final NotificationChannel channel;
  final String title;
  final String body;
  final String route;
  final DateTime createdAt;
  final bool isRead;
  final Map<String, String> data;

  AppNotificationItem copyWith({bool? isRead}) => AppNotificationItem(
        id: id,
        channel: channel,
        title: title,
        body: body,
        route: route,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
        data: data,
      );
}

/// Kullanıcının 3 kanal bazlı bildirim tercihi (`public.notification_preferences`).
class NotificationPreferences {
  const NotificationPreferences({
    this.groupReminders = true,
    this.appUpdates = true,
    this.campaigns = true,
  });

  final bool groupReminders;
  final bool appUpdates;
  final bool campaigns;

  NotificationPreferences copyWith({
    bool? groupReminders,
    bool? appUpdates,
    bool? campaigns,
  }) =>
      NotificationPreferences(
        groupReminders: groupReminders ?? this.groupReminders,
        appUpdates: appUpdates ?? this.appUpdates,
        campaigns: campaigns ?? this.campaigns,
      );
}

/// Sunucudan okunan sürüm kontrol yapılandırması (`public.app_config`).
class AppVersionConfig {
  const AppVersionConfig({
    required this.latestVersion,
    required this.minSupportedVersion,
    this.releaseNotes = '',
    this.updateUrl = '',
  });

  final String latestVersion;
  final String minSupportedVersion;
  final String releaseNotes;
  final String updateUrl;
}
