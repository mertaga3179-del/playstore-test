// Saf Dart escrow (emanet puan) motoru. Flutter/UI bağımlılığı yoktur.
import '../economy/app_economy.dart';
import 'clock.dart';

const List<int> kCheckpoints = AppEconomy.groupCheckinDays;

/// Gün 1: %10, Gün 4: %15, Gün 7: %20, Gün 11: %20, Gün 14: %35.
const Map<int, int> kCheckpointPercent = {
  1: 10,
  4: 15,
  7: 20,
  11: 20,
  14: 35,
};

enum ListingTier { free, paidV2 }

enum EscrowState {
  pendingInstall,
  activeWait,
  checkpointOpen,
  gracePeriod,
  forfeited,
  completed,
}

enum CheckpointPhase { done, upcoming, open, grace, missed }

/// `autoApproved`: gönderimden 48 saat sonra itiraz gelmedi.
enum SubmissionStatus { pendingReview, autoApproved, approved, objected, burned }

enum ForfeitReason { installTimeout, missedWindow, leftEarly }

enum EscrowEventType { autoApproved, approved, objected, forfeited, completed }

enum SubmitRejection { terminal, notNextCheckpoint, windowClosed }

class EscrowRules {
  EscrowRules._();

  static const installWindow = Duration(hours: 12);
  static const checkpointWindow = Duration(hours: 24);
  static const graceWindow = Duration(hours: 12);
  static const approvalDelay = Duration(hours: 48);
  static const pauseAfter = Duration(days: 3);

  static const forfeitTrustPenalty = -AppEconomy.groupEarlyDropTrustPenalty;
  static const completionTrustBonus = AppEconomy.groupCompletionTrustBonus;
  static const dropCooldown = Duration(days: AppEconomy.groupDropCooldownDays);

  static const highRewardTrust = 80;
  static const newListingTrust = 75;
  static const highRewardThreshold = 120;
}

class Submission {
  Submission({
    required this.checkpoint,
    required this.submittedAt,
    required this.points,
    this.status = SubmissionStatus.pendingReview,
  });

  final int checkpoint;
  final DateTime submittedAt;
  final int points;
  SubmissionStatus status;

  DateTime get approvalAt => submittedAt.add(EscrowRules.approvalDelay);
}

class EscrowEvent {
  const EscrowEvent({
    required this.type,
    required this.sessionId,
    this.checkpoint,
    this.points = 0,
    this.trustDelta = 0,
    this.slotReleased = false,
    this.reason,
  });

  final EscrowEventType type;
  final String sessionId;
  final int? checkpoint;
  final int points;
  final int trustDelta;
  final bool slotReleased;
  final ForfeitReason? reason;
}

class SubmitResult {
  const SubmitResult({
    required this.accepted,
    this.rejection,
    this.events = const [],
    this.usedGrace = false,
  });

  final bool accepted;
  final SubmitRejection? rejection;
  final List<EscrowEvent> events;
  final bool usedGrace;
}

/// Bir kullanıcının tek bir testteki emanet oturumu.
class EscrowSession {
  EscrowSession({
    required this.id,
    required this.reward,
    required this.joinedAt,
    required this.slices,
  }) : evaluatedAt = joinedAt;

  final String id;
  final int reward;
  final DateTime joinedAt;
  final Map<int, int> slices;

  EscrowState state = EscrowState.pendingInstall;
  bool graceUsed = false;
  bool slotReleased = false;
  ForfeitReason? forfeitReason;
  int released = 0;
  int lockedRemaining = 0;
  int burned = 0;
  DateTime evaluatedAt;
  final Map<int, Submission> submissions = {};

  bool get isTerminal =>
      state == EscrowState.forfeited || state == EscrowState.completed;

  int? get nextCheckpoint {
    for (final cp in kCheckpoints) {
      if (!submissions.containsKey(cp)) return cp;
    }
    return null;
  }

  int get pendingReviewPoints => submissions.values
      .where((s) => s.status == SubmissionStatus.pendingReview)
      .fold(0, (a, s) => a + s.points);

  DateTime opensAt(int cp) =>
      cp == kCheckpoints.first ? joinedAt : joinedAt.add(Duration(days: cp - 1));

  DateTime closesAt(int cp) => cp == kCheckpoints.first
      ? joinedAt.add(EscrowRules.installWindow)
      : opensAt(cp).add(EscrowRules.checkpointWindow);

  DateTime graceEndsAt(int cp) => closesAt(cp).add(EscrowRules.graceWindow);

  /// [evaluatedAt] anına göre kontrol penceresi durumu. Aralıklar yarı açıktır:
  /// [opensAt, closesAt) açık, [closesAt, graceEndsAt) telafi.
  CheckpointPhase phaseOf(int cp) {
    if (submissions.containsKey(cp)) return CheckpointPhase.done;
    final now = evaluatedAt;
    if (now.isBefore(opensAt(cp))) return CheckpointPhase.upcoming;
    if (now.isBefore(closesAt(cp))) {
      return isTerminal ? CheckpointPhase.missed : CheckpointPhase.open;
    }
    if (cp != kCheckpoints.first &&
        !graceUsed &&
        !isTerminal &&
        now.isBefore(graceEndsAt(cp))) {
      return CheckpointPhase.grace;
    }
    return CheckpointPhase.missed;
  }
}

enum JoinCheckResult { ok, trustTooLow }

class TrustPolicy {
  TrustPolicy._();

  static int apply(int trust, int delta) => (trust + delta).clamp(0, 100);

  /// %80 altı: yüksek ödüllü / V2 ücretli ilanlara katılamaz.
  static bool canJoin({
    required int trust,
    required int reward,
    ListingTier tier = ListingTier.free,
  }) {
    final restricted = tier == ListingTier.paidV2 ||
        reward >= EscrowRules.highRewardThreshold;
    return !restricted || trust >= EscrowRules.highRewardTrust;
  }

  /// %75 altı: yeni ilan açma limiti (aynı anda en fazla 1 ilan).
  static bool canOpenListing({required int trust, required int ownListings}) =>
      trust >= EscrowRules.newListingTrust || ownListings < 1;
}

/// Grup havuzu: 16 kontenjan (12 aktif + 4 yedek). V2 şablonu: 20 slot, 1.5x-2x çarpan.
class PoolTemplate {
  const PoolTemplate._(this.tier, this.minSlots, this.maxSlots,
      this.minMultiplier, this.maxMultiplier);

  static const free = PoolTemplate._(
    ListingTier.free,
    AppEconomy.groupTotalSeats,
    AppEconomy.groupTotalSeats,
    1.0,
    1.0,
  );
  static const paidV2 = PoolTemplate._(ListingTier.paidV2, 20, 20, 1.5, 2.0);

  final ListingTier tier;
  final int minSlots;
  final int maxSlots;
  final double minMultiplier;
  final double maxMultiplier;

  bool validSlots(int n) => n >= minSlots && n <= maxSlots;

  int rewardFor(int baseReward, [double multiplier = 1.0]) {
    if (multiplier < minMultiplier || multiplier > maxMultiplier) {
      throw ArgumentError('Çarpan $minMultiplier-$maxMultiplier aralığında olmalı');
    }
    return (baseReward * multiplier).round();
  }
}

class EscrowEngine {
  EscrowEngine(this.clock);

  final Clock clock;

  /// Sabit oranlı dağılım; yuvarlama farkı Gün 14'e eklenir.
  static Map<int, int> distribute(int reward) {
    final out = <int, int>{};
    var others = 0;
    for (final cp in kCheckpoints) {
      if (cp == kCheckpoints.last) continue;
      final v = (reward * kCheckpointPercent[cp]! + 50) ~/ 100;
      out[cp] = v;
      others += v;
    }
    out[kCheckpoints.last] = reward - others;
    return out;
  }

  /// Aktif, [EscrowRules.pauseAfter] süresinden fazla geciken görevi olan kullanıcının
  /// kendi ilanına yeni testçi alımı durur. Saat ilerletilmiş ama motor henüz
  /// değerlendirmemiş (tick edilmemiş) oturumlar da dahil edilir.
  static bool isListingPaused(Iterable<EscrowSession> sessions, DateTime now) {
    return sessions.any((s) {
      if (s.isTerminal) return false;
      final cp = s.nextCheckpoint;
      if (cp == null) return false;
      return now.difference(s.closesAt(cp)) > EscrowRules.pauseAfter;
    });
  }

  EscrowSession join({required String id, required int reward}) {
    return EscrowSession(
      id: id,
      reward: reward,
      joinedAt: clock.now(),
      slices: distribute(reward),
    );
  }

  /// Saat kaynaklı geçişleri uygular: otomatik onay, pencere durumu, ceza.
  List<EscrowEvent> advance(EscrowSession s) {
    final events = <EscrowEvent>[];
    if (s.isTerminal) return events;
    final now = clock.now();
    if (now.isBefore(s.evaluatedAt)) return events;
    s.evaluatedAt = now;

    for (final sub in s.submissions.values) {
      if (sub.status == SubmissionStatus.pendingReview &&
          !now.isBefore(sub.approvalAt)) {
        sub.status = SubmissionStatus.autoApproved;
        s.lockedRemaining -= sub.points;
        s.released += sub.points;
        events.add(EscrowEvent(
          type: EscrowEventType.autoApproved,
          sessionId: s.id,
          checkpoint: sub.checkpoint,
          points: sub.points,
        ));
      }
    }

    final cp = s.nextCheckpoint;
    if (cp == null) return events;
    switch (s.phaseOf(cp)) {
      case CheckpointPhase.upcoming:
        s.state = cp == kCheckpoints.first
            ? EscrowState.pendingInstall
            : EscrowState.activeWait;
      case CheckpointPhase.open:
        s.state = cp == kCheckpoints.first
            ? EscrowState.pendingInstall
            : EscrowState.checkpointOpen;
      case CheckpointPhase.grace:
        s.state = EscrowState.gracePeriod;
      case CheckpointPhase.missed:
        events.add(_forfeit(
          s,
          cp == kCheckpoints.first
              ? ForfeitReason.installTimeout
              : ForfeitReason.missedWindow,
        ));
      case CheckpointPhase.done:
        break;
    }
    return events;
  }

  SubmitResult submitCheckpoint(EscrowSession s, int cp) {
    final events = advance(s);
    if (s.isTerminal) {
      return SubmitResult(
          accepted: false, rejection: SubmitRejection.terminal, events: events);
    }
    if (s.nextCheckpoint != cp) {
      return SubmitResult(
          accepted: false,
          rejection: SubmitRejection.notNextCheckpoint,
          events: events);
    }
    final phase = s.phaseOf(cp);
    if (phase != CheckpointPhase.open && phase != CheckpointPhase.grace) {
      return SubmitResult(
          accepted: false, rejection: SubmitRejection.windowClosed, events: events);
    }

    final usedGrace = phase == CheckpointPhase.grace;
    if (usedGrace) s.graceUsed = true;

    final now = clock.now();
    final slice = s.slices[cp]!;
    final sub = Submission(checkpoint: cp, submittedAt: now, points: slice);
    s.submissions[cp] = sub;

    if (cp == kCheckpoints.first) {
      sub.status = SubmissionStatus.approved;
      s.released += slice;
      s.lockedRemaining += s.reward - slice;
      s.state = EscrowState.activeWait;
    } else if (cp == kCheckpoints.last) {
      final freed = s.lockedRemaining;
      s.released += freed;
      s.lockedRemaining = 0;
      for (final x in s.submissions.values) {
        if (x.status == SubmissionStatus.pendingReview) {
          x.status = SubmissionStatus.approved;
        }
      }
      s.state = EscrowState.completed;
      events.add(EscrowEvent(
        type: EscrowEventType.completed,
        sessionId: s.id,
        checkpoint: cp,
        points: freed,
        trustDelta: EscrowRules.completionTrustBonus,
      ));
    } else {
      s.state = EscrowState.activeWait;
    }
    return SubmitResult(accepted: true, events: events, usedGrace: usedGrace);
  }

  /// Erken ayrılma: kalan kilitli bakiye yanar, slot açılır.
  List<EscrowEvent> leaveEarly(EscrowSession s) {
    final events = advance(s);
    if (!s.isTerminal) events.add(_forfeit(s, ForfeitReason.leftEarly));
    return events;
  }

  /// Geliştirici onayı: incelemedeki dilim kilitten hemen serbest kalır.
  List<EscrowEvent> approveSubmission(EscrowSession s, int cp) {
    final events = advance(s);
    final sub = s.submissions[cp];
    if (sub == null || sub.status != SubmissionStatus.pendingReview) return events;
    sub.status = SubmissionStatus.approved;
    s.lockedRemaining -= sub.points;
    s.released += sub.points;
    events.add(EscrowEvent(
      type: EscrowEventType.approved,
      sessionId: s.id,
      checkpoint: cp,
      points: sub.points,
    ));
    return events;
  }

  /// Geliştirici itirazı: 48 saat dolmadan yapılırsa o dilim yanar.
  List<EscrowEvent> objectSubmission(EscrowSession s, int cp) {
    final events = advance(s);
    final sub = s.submissions[cp];
    if (sub == null || sub.status != SubmissionStatus.pendingReview) return events;
    sub.status = SubmissionStatus.objected;
    s.lockedRemaining -= sub.points;
    s.burned += sub.points;
    events.add(EscrowEvent(
      type: EscrowEventType.objected,
      sessionId: s.id,
      checkpoint: cp,
      points: sub.points,
    ));
    return events;
  }

  EscrowEvent _forfeit(EscrowSession s, ForfeitReason reason) {
    final burned = s.lockedRemaining;
    s.burned += burned;
    s.lockedRemaining = 0;
    s.state = EscrowState.forfeited;
    s.forfeitReason = reason;
    s.slotReleased = true;
    for (final sub in s.submissions.values) {
      if (sub.status == SubmissionStatus.pendingReview) {
        sub.status = SubmissionStatus.burned;
      }
    }
    return EscrowEvent(
      type: EscrowEventType.forfeited,
      sessionId: s.id,
      points: burned,
      trustDelta: EscrowRules.forfeitTrustPenalty,
      slotReleased: true,
      reason: reason,
    );
  }
}
