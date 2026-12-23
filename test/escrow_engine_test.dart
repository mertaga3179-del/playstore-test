import 'package:betakilit/core/economy/app_economy.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/escrow_engine.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime.utc(2026, 1, 1, 9);

({FakeClock clock, EscrowEngine engine}) setup() {
  final clock = FakeClock(t0);
  return (clock: clock, engine: EscrowEngine(clock));
}

void main() {
  group('Clock', () {
    test('FakeClock UTC döner ve ileri sarılır, geri sarılamaz', () {
      final c = FakeClock(DateTime.utc(2026, 1, 1, 12));
      expect(c.now().isUtc, isTrue);
      c.advance(const Duration(hours: 5));
      expect(c.now(), DateTime.utc(2026, 1, 1, 17));
      expect(() => c.advance(const Duration(hours: -1)), throwsArgumentError);
      expect(const SystemUtcClock().now().isUtc, isTrue);
    });
  });

  group('Puan dağılımı', () {
    test('100 puan: 10/15/20/20/35, toplam 100', () {
      final d = EscrowEngine.distribute(100);
      expect(d, {1: 10, 4: 15, 7: 20, 11: 20, 14: 35});
      expect(d.values.reduce((a, b) => a + b), 100);
    });

    test('150 puan: yuvarlama farkı Gün 14e eklenir, toplam 150', () {
      final d = EscrowEngine.distribute(150);
      expect(d, {1: 15, 4: 23, 7: 30, 11: 30, 14: 52});
      expect(d.values.reduce((a, b) => a + b), 150);
    });

    test('Tuhaf tutarlarda toplam her zaman korunur', () {
      for (final r in [1, 7, 33, 99, 101, 127, 333]) {
        expect(EscrowEngine.distribute(r).values.reduce((a, b) => a + b), r);
      }
    });
  });

  group('14 günlük akış', () {
    test('sorunsuz tamamlama: tüm puan serbest, güven +10', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      expect(s.state, EscrowState.pendingInstall);

      x.clock.advance(const Duration(hours: 2));
      var r = x.engine.submitCheckpoint(s, 1);
      expect(r.accepted, isTrue);
      expect(s.released, 10);
      expect(s.lockedRemaining, 90);
      expect(s.state, EscrowState.activeWait);

      x.clock.set(t0.add(const Duration(days: 3)));
      x.engine.advance(s);
      expect(s.state, EscrowState.checkpointOpen);
      r = x.engine.submitCheckpoint(s, 4);
      expect(r.accepted, isTrue);
      expect(s.lockedRemaining, 90); // 48 saat onay bekliyor
      expect(s.pendingReviewPoints, 15);

      x.clock.set(t0.add(const Duration(days: 6)));
      r = x.engine.submitCheckpoint(s, 7);
      expect(r.accepted, isTrue);
      expect(s.released, 10 + 15); // Gün 4 otomatik onaylandı

      x.clock.set(t0.add(const Duration(days: 10)));
      r = x.engine.submitCheckpoint(s, 11);
      expect(r.accepted, isTrue);

      x.clock.set(t0.add(const Duration(days: 13)));
      r = x.engine.submitCheckpoint(s, 14);
      expect(r.accepted, isTrue);
      expect(s.state, EscrowState.completed);
      expect(s.released, 100);
      expect(s.lockedRemaining, 0);
      expect(s.burned, 0);
      final done = r.events.singleWhere((e) => e.type == EscrowEventType.completed);
      expect(done.trustDelta, AppEconomy.groupCompletionTrustBonus);
    });

    test('Erken gönderim ve sıra dışı kontrol reddedilir', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      x.engine.submitCheckpoint(s, 1);
      x.clock.advance(const Duration(days: 1));
      expect(x.engine.submitCheckpoint(s, 4).rejection,
          SubmitRejection.windowClosed);
      expect(x.engine.submitCheckpoint(s, 7).rejection,
          SubmitRejection.notNextCheckpoint);
    });
  });

  group('Telafi hakkı', () {
    test('1. kaçırmada çalışır, puan kesilmez; 2. kaçırmada ceza', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      x.engine.submitCheckpoint(s, 1);

      // Gün 4 penceresi (3g..4g) kaçırılır.
      x.clock.set(t0.add(const Duration(days: 4)));
      x.engine.advance(s);
      expect(s.state, EscrowState.gracePeriod);
      final r = x.engine.submitCheckpoint(s, 4);
      expect(r.accepted, isTrue);
      expect(r.usedGrace, isTrue);
      expect(s.graceUsed, isTrue);
      expect(s.burned, 0);
      expect(s.state, EscrowState.activeWait);

      // Gün 7 penceresi (6g..7g) kaçırılır: telafi hakkı yok.
      x.clock.set(t0.add(const Duration(days: 7)));
      final ev = x.engine.advance(s);
      expect(s.state, EscrowState.forfeited);
      expect(ev.any((e) => e.type == EscrowEventType.forfeited), isTrue);
      expect(x.engine.submitCheckpoint(s, 7).rejection, SubmitRejection.terminal);
    });

    test('Telafi süresi de dolarsa kalan kilit yanar', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      x.engine.submitCheckpoint(s, 1);
      x.clock.set(t0.add(const Duration(days: 4, hours: 11)));
      x.engine.advance(s);
      expect(s.state, EscrowState.gracePeriod);
      x.clock.set(t0.add(const Duration(days: 4, hours: 12)));
      x.engine.advance(s);
      expect(s.state, EscrowState.forfeited);
    });
  });

  group('Otomatik onay', () {
    test('48 saat itiraz gelmezse dilim kilitten çıkar', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      x.engine.submitCheckpoint(s, 1);
      x.clock.set(t0.add(const Duration(days: 3)));
      x.engine.submitCheckpoint(s, 4);
      final submittedAt = x.clock.now();

      x.clock.set(submittedAt.add(const Duration(hours: 47, minutes: 59)));
      expect(x.engine.advance(s), isEmpty);
      expect(s.released, 10);

      x.clock.set(submittedAt.add(const Duration(hours: 48)));
      final ev = x.engine.advance(s);
      expect(ev.single.type, EscrowEventType.autoApproved);
      expect(ev.single.points, 15);
      expect(s.released, 25);
      expect(s.lockedRemaining, 75);
      expect(s.submissions[4]!.status, SubmissionStatus.autoApproved);
    });

    test('Süre dolmadan itiraz dilimi yakar', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      x.engine.submitCheckpoint(s, 1);
      x.clock.set(t0.add(const Duration(days: 3)));
      x.engine.submitCheckpoint(s, 4);
      x.clock.advance(const Duration(hours: 10));
      x.engine.objectSubmission(s, 4);
      expect(s.burned, 15);
      expect(s.lockedRemaining, 75);
      x.clock.advance(const Duration(days: 2));
      x.engine.advance(s);
      expect(s.released, 10);
    });
  });

  group('Ceza', () {
    test('Pencere kaçırma: kilitli puan yanar, -15 güven, slot açılır', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      x.engine.submitCheckpoint(s, 1);
      x.clock.set(t0.add(const Duration(days: 5)));
      final ev = x.engine.advance(s);
      final f = ev.singleWhere((e) => e.type == EscrowEventType.forfeited);
      expect(f.points, 90);
      expect(f.trustDelta, -AppEconomy.groupEarlyDropTrustPenalty);
      expect(f.slotReleased, isTrue);
      expect(f.reason, ForfeitReason.missedWindow);
      expect(s.lockedRemaining, 0);
      expect(s.burned, 90);
      expect(s.released, 10);
      expect(s.slotReleased, isTrue);
    });

    test('Erken ayrılma aynı cezayı uygular', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 150);
      x.engine.submitCheckpoint(s, 1);
      final ev = x.engine.leaveEarly(s);
      final f = ev.singleWhere((e) => e.type == EscrowEventType.forfeited);
      expect(f.points, 135);
      expect(f.trustDelta, -AppEconomy.groupEarlyDropTrustPenalty);
      expect(f.slotReleased, isTrue);
      expect(f.reason, ForfeitReason.leftEarly);
      expect(s.state, EscrowState.forfeited);
    });

    test('12 saatte ilk doğrulama yoksa slot düşer', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      x.clock.advance(const Duration(hours: 11));
      expect(x.engine.advance(s), isEmpty);
      x.clock.advance(const Duration(hours: 1));
      final ev = x.engine.advance(s);
      expect(ev.single.reason, ForfeitReason.installTimeout);
      expect(ev.single.slotReleased, isTrue);
      expect(s.burned, 0);
    });
  });

  group('İlan duraklatma ve güven kısıtları', () {
    test('3 günden fazla gecikme kendi ilanını duraklatır', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      x.engine.submitCheckpoint(s, 1);
      // Gün 4 penceresi 4. günde kapanır; motor değerlendirmeden saat ilerler.
      final closes = s.closesAt(4);
      expect(
          EscrowEngine.isListingPaused([s], closes.add(const Duration(days: 3))),
          isFalse);
      expect(
          EscrowEngine.isListingPaused(
              [s], closes.add(const Duration(days: 3, minutes: 1))),
          isTrue);
      x.clock.set(closes.add(const Duration(days: 4)));
      x.engine.advance(s); // elendi: artık aktif görev yok
      expect(EscrowEngine.isListingPaused([s], x.clock.now()), isFalse);
    });

    test('Gecikmesi olmayan kullanıcı duraklatılmaz', () {
      final x = setup();
      final s = x.engine.join(id: 'a', reward: 100);
      x.engine.submitCheckpoint(s, 1);
      expect(EscrowEngine.isListingPaused([s], x.clock.now()), isFalse);
    });

    test('%80 altı yüksek ödüllü / V2 ilanlara katılamaz', () {
      expect(TrustPolicy.canJoin(trust: 79, reward: 150), isFalse);
      expect(TrustPolicy.canJoin(trust: 80, reward: 150), isTrue);
      expect(TrustPolicy.canJoin(trust: 79, reward: 100), isTrue);
      expect(
          TrustPolicy.canJoin(
              trust: 79, reward: 100, tier: ListingTier.paidV2),
          isFalse);
    });

    test('%75 altı yeni ilan limiti', () {
      expect(TrustPolicy.canOpenListing(trust: 74, ownListings: 1), isFalse);
      expect(TrustPolicy.canOpenListing(trust: 74, ownListings: 0), isTrue);
      expect(TrustPolicy.canOpenListing(trust: 75, ownListings: 3), isTrue);
    });

    test('Güven skoru 0-100 arasında sınırlanır', () {
      expect(TrustPolicy.apply(95, AppEconomy.groupCompletionTrustBonus), 100);
      expect(TrustPolicy.apply(5, -AppEconomy.groupEarlyDropTrustPenalty), 0);
    });

    test('Havuz şablonları ve 6/10 AppEconomy sabitleri tutarlıdır', () {
      expect(AppEconomy.startingPoints, 0);
      expect(AppEconomy.discoverRewardPoints, 15);
      expect(AppEconomy.discoverDailyLimit, 6);
      expect(AppEconomy.discoverDailyMaxPoints, 90);
      expect(AppEconomy.discoverSlotCost, 25);
      expect(AppEconomy.discoverSlotBurnPoints, 10);
      expect(AppEconomy.discoverDefaultSlots, 4);
      expect(AppEconomy.discoverDefaultPackageCost, 100);
      expect(AppEconomy.groupActiveSeats, 12);
      expect(AppEconomy.groupBackupSeats, 4);
      expect(AppEconomy.groupTotalSeats, 16);
      expect(AppEconomy.groupDurationDays, 14);
      expect(AppEconomy.groupCheckinDays, [1, 4, 7, 11, 14]);
      expect(AppEconomy.groupEntryTotalPoints, 120);
      expect(AppEconomy.groupRefundableDeposit, 80);
      expect(AppEconomy.groupPlatformBurnFee, 40);
      expect(AppEconomy.groupMissedCheckinPenalty, 0);
      expect(AppEconomy.groupEarlyDropTrustPenalty, 15);
      expect(AppEconomy.groupCompletionTrustBonus, 10);
      expect(AppEconomy.groupDropCooldownDays, 7);

      final freshWallet = Wallet();
      expect(freshWallet.available, 0);
      expect(freshWallet.hasTrustScore, isFalse);

      expect(PoolTemplate.free.validSlots(16), isTrue);
      expect(PoolTemplate.free.validSlots(17), isFalse);
      expect(PoolTemplate.paidV2.validSlots(20), isTrue);
      expect(PoolTemplate.paidV2.validSlots(18), isFalse);
      expect(PoolTemplate.paidV2.rewardFor(100, 1.5), 150);
      expect(PoolTemplate.paidV2.rewardFor(100, 2.0), 200);
      expect(() => PoolTemplate.paidV2.rewardFor(100, 2.5), throwsArgumentError);
    });
  });
}
