/// BetaKilit tek merkezi 6/10 (Orta-Dengeli) ekonomi, güven puanı (GP) ve grup kuralları.
/// Tüm ekranlar, motorlar ve depolar yalnızca bu kaynaktan okur.
enum GroupTier {
  master,
  verified,
  reliable,
  risky,
  probation,
  restricted,
}

extension GroupTierL10n on GroupTier {
  String get labelKey => switch (this) {
        GroupTier.master => 'tier.master',
        GroupTier.verified => 'tier.verified',
        GroupTier.reliable => 'tier.reliable',
        GroupTier.risky => 'tier.risky',
        GroupTier.probation => 'tier.probation',
        GroupTier.restricted => 'tier.restricted',
      };
}

/// Güven puanı kademesine göre dinamik grup giriş/teminat koşulları.
class GroupEntryTerms {
  const GroupEntryTerms({
    required this.tier,
    required this.minReputation,
    required this.maxReputation,
    required this.entryPoints,
    required this.refundPoints,
    required this.feePoints,
    required this.canJoin,
  });

  final GroupTier tier;
  final int minReputation;
  final int? maxReputation;
  final int entryPoints;
  final int refundPoints;
  final int feePoints;
  final bool canJoin;

  String get rangeLabel {
    if (!canJoin) return '< ${AppEconomy.reputationBanThreshold}';
    if (maxReputation == null) return '$minReputation+';
    return '$minReputation–$maxReputation';
  }
}

/// Grup ayrılma, kurulum gecikmesi veya erişilemeyen uygulama kural sonucu.
class GroupPenaltyOutcome {
  const GroupPenaltyOutcome({
    required this.refundReturned,
    required this.pointsBurned,
    required this.reputationDelta,
    required this.removedFromGroup,
  });

  final int refundReturned;
  final int pointsBurned;
  final int reputationDelta;
  final bool removedFromGroup;
}

class AppEconomy {
  AppEconomy._();

  /// Yeni hesap başlangıç puanı (`0`). Güven skoru ilk doğrulanmış işleme kadar `Yeni` gösterilir.
  static const int startingPoints = 0;

  // ---- Keşfet (Yayındaki Uygulamalar) ----
  /// İndir -> 30 sn dolaş -> Uygulama içi değerlendir ödülü (`+15 Puan`).
  static const int discoverRewardPoints = 15;

  /// Keşfet 2. adım zorunlu minimum keşif süresi (saniye).
  static const int discoverExploreSeconds = 30;

  /// Keşfet 3. adım yazılı geri bildirim girildiyse minimum karakter.
  static const int discoverMinFeedbackChars = 10;

  /// Günlük Keşfet ödül limiti (6 uygulama = günlük maks 90 Puan).
  static const int discoverDailyLimit = 6;
  static const int discoverDailyMaxPoints =
      discoverRewardPoints * discoverDailyLimit; // 90

  /// Kendi uygulamanı Keşfet'e ekleme: testçi kontenjanı başına 25 Puan (15 testçiye, 10 yakım).
  static const int discoverSlotCost = 25;
  static const int discoverSlotBurnPoints =
      discoverSlotCost - discoverRewardPoints; // 10

  /// Önerilen paket: 4 kontenjan = 100 Puan (tekli 1 = 25 seçilebilir).
  static const int discoverDefaultSlots = 4;
  static const int discoverDefaultPackageCost =
      discoverSlotCost * discoverDefaultSlots; // 100

  // ---- Gruplar (14 Günlük Kapalı Beta — Ekstra Puan Yok) ----
  static const int groupActiveSeats = 12;
  static const int groupBackupSeats = 4;
  static const int groupTotalSeats = groupActiveSeats + groupBackupSeats; // 16
  static const int groupDurationDays = 14;
  static const List<int> groupCheckinDays = [1, 4, 7, 11, 14];

  /// Standart (`Güvenilir` · 80–149 GP) kademe grup giriş maliyeti (80 iade + 40 hizmet payı).
  static const int groupEntryTotalPoints = 120;
  static const int groupRefundableDeposit = 80;
  static const int groupPlatformBurnFee = 40;

  /// Günlük eksik görevde ayrı puan kesintisi yapılmaz; `%70 / 3 ihtar` kuralı esastır.
  static const int groupMissedCheckinPenalty = 0;

  /// Erken çıkış güven skoru cezası (-15).
  static const int groupEarlyDropTrustPenalty = 15;

  /// 14 günlük sorunsuz tamamlama güven skoru bonusu (+10).
  static const int groupCompletionTrustBonus = 10;

  /// Erken çıkış sonrası yeni gruba katılım bekleme süresi (7 gün).
  static const int groupDropCooldownDays = 7;

  // ---- Güven Puanı (Reputation / GP) ve Gelişmiş Grup Kuralları ----
  static const int startingReputation = 100;
  static const int reputationFinishBonus = 15;
  static const int reputationQuitOrKickPenalty = 25;
  static const int reputationEarlyLeaveOrSetupPenalty = 10;
  static const int reputationBanThreshold = 20;
  static const double dailyMinCompletionRatio = 0.70;
  static const int maxStrikesBeforeKick = 3;
  static const int inaccessibleReportThreshold = 5;

  /// 6 kademeli dinamik grup giriş tablosu (6/10 Orta-Dengeli · yüksekten düşüğe).
  static const List<GroupEntryTerms> reputationTiers = [
    GroupEntryTerms(
      tier: GroupTier.master,
      minReputation: 200,
      maxReputation: null,
      entryPoints: 60,
      refundPoints: 40,
      feePoints: 20,
      canJoin: true,
    ),
    GroupEntryTerms(
      tier: GroupTier.verified,
      minReputation: 150,
      maxReputation: 199,
      entryPoints: 90,
      refundPoints: 60,
      feePoints: 30,
      canJoin: true,
    ),
    GroupEntryTerms(
      tier: GroupTier.reliable,
      minReputation: 80,
      maxReputation: 149,
      entryPoints: 120,
      refundPoints: 80,
      feePoints: 40,
      canJoin: true,
    ),
    GroupEntryTerms(
      tier: GroupTier.risky,
      minReputation: 60,
      maxReputation: 79,
      entryPoints: 240,
      refundPoints: 120,
      feePoints: 120,
      canJoin: true,
    ),
    GroupEntryTerms(
      tier: GroupTier.probation,
      minReputation: 20,
      maxReputation: 59,
      entryPoints: 380,
      refundPoints: 160,
      feePoints: 220,
      canJoin: true,
    ),
    GroupEntryTerms(
      tier: GroupTier.restricted,
      minReputation: 0,
      maxReputation: 19,
      entryPoints: 0,
      refundPoints: 0,
      feePoints: 0,
      canJoin: false,
    ),
  ];

  /// Verilen Güven Puanı (`rep`) için dinamik grup giriş/teminat koşullarını döndürür.
  static GroupEntryTerms entryTermsForReputation(int rep) {
    if (rep >= 200) return reputationTiers[0];
    if (rep >= 150) return reputationTiers[1];
    if (rep >= 80) return reputationTiers[2];
    if (rep >= 60) return reputationTiers[3];
    if (rep >= reputationBanThreshold) return reputationTiers[4];
    return reputationTiers[5];
  }

  /// Sonraki Güven Puanı kademesi bilgisi (`Gruplar` ve `Profil` ekranlarında tek ortak kaynak).
  static ({int target, int needed, String tierKey, int entry})?
      nextReputationTier(int rep) {
    if (rep >= 200) return null;
    final nextTarget = rep >= 150
        ? 200
        : rep >= 80
            ? 150
            : rep >= 60
                ? 80
                : rep >= reputationBanThreshold
                    ? 60
                    : reputationBanThreshold;
    final t = entryTermsForReputation(nextTarget);
    return (
      target: nextTarget,
      needed: (nextTarget - rep).clamp(0, 999),
      tierKey: t.tier.labelKey,
      entry: t.entryPoints,
    );
  }

  /// Günlük görev tamamlama oranının `%70` altında kalıp kalmadığını kontrol eder.
  static bool isDailyCompletionInsufficient({
    required int completedApps,
    required int totalApps,
  }) {
    if (totalApps <= 0) return false;
    final clamped = completedApps.clamp(0, totalApps);
    return (clamped / totalApps) < dailyMinCompletionRatio;
  }

  /// Gün sonu ihtar sayacını günceller (`< %70` ise +1 ihtar; ayrı puan kesintisi yok).
  static int evaluateDailyStrikes({
    required int currentStrikes,
    required int completedApps,
    required int totalApps,
  }) {
    final safeCurrent = currentStrikes < 0 ? 0 : currentStrikes;
    return isDailyCompletionInsufficient(
      completedApps: completedApps,
      totalApps: totalApps,
    )
        ? safeCurrent + 1
        : safeCurrent;
  }

  /// `3` ve üzeri ihtarda gruptan çıkarma kuralı (yatırılan giriş puanı yanar, `-25 GP`).
  static bool shouldKickForStrikes(int strikes) =>
      strikes >= maxStrikesBeforeKick;

  /// Başlamadan ayrılma veya kurulum aşamasında gecikme: `-10 GP`, hizmet payı yanar.
  static GroupPenaltyOutcome beforeStartOrSetupPenalty(GroupEntryTerms terms) {
    return GroupPenaltyOutcome(
      refundReturned: terms.refundPoints,
      pointsBurned: terms.feePoints,
      reputationDelta: -reputationEarlyLeaveOrSetupPenalty,
      removedFromGroup: true,
    );
  }

  /// Test başladıktan sonra yarıda ayrılma veya 3 ihtarla atılma: tüm giriş puanı yanar, `-25 GP`.
  static GroupPenaltyOutcome activeQuitOrKickPenalty(GroupEntryTerms terms) {
    return GroupPenaltyOutcome(
      refundReturned: 0,
      pointsBurned: terms.entryPoints,
      reputationDelta: -reputationQuitOrKickPenalty,
      removedFromGroup: true,
    );
  }

  /// 5 üye erişilemiyor bildirimi eşiği: `-10 GP` ve iade tutarının yarısı döner.
  static GroupPenaltyOutcome inaccessibleRemovalOutcome(
    GroupEntryTerms terms, {
    required int reportCount,
  }) {
    if (reportCount < inaccessibleReportThreshold) {
      return const GroupPenaltyOutcome(
        refundReturned: 0,
        pointsBurned: 0,
        reputationDelta: 0,
        removedFromGroup: false,
      );
    }
    final halfRefund = terms.refundPoints ~/ 2;
    return GroupPenaltyOutcome(
      refundReturned: halfRefund,
      pointsBurned: (terms.entryPoints - halfRefund).clamp(0, terms.entryPoints),
      reputationDelta: -reputationEarlyLeaveOrSetupPenalty,
      removedFromGroup: true,
    );
  }

  /// Negatif bakiye veya negatif güven puanı oluşmasını engeller.
  static int applyBalanceDelta(int currentBalance, int delta) {
    final next = currentBalance + delta;
    return next < 0 ? 0 : next;
  }

  static int applyReputationDelta(int currentReputation, int delta) {
    final next = currentReputation + delta;
    return next < 0 ? 0 : next;
  }
}
