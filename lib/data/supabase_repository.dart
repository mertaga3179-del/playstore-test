import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/economy/app_economy.dart';
import '../core/services/clock.dart';
import '../core/services/escrow_engine.dart';
import '../models/models.dart';
import 'repository.dart';

/// Sunucu/ağ kaynaklı depo hatası; TR/EN `errorKey` taşır.
class RepositoryFailure implements Exception {
  const RepositoryFailure(this.errorKey, [this.detail]);
  final String errorKey;
  final String? detail;

  @override
  String toString() => 'RepositoryFailure($errorKey${detail == null ? '' : ': $detail'})';
}

/// Gerçek Supabase veri katmanı (`supabase/schema.sql` ile birebir uyumlu).
/// İstemci doğrudan `points_ledger`, `available_points`, `locked_points` veya
/// `trust_score` güncellemez; tüm kritik geçişler UTC sunucu RPC'lerinden geçer.
class SupabaseRepository implements Repository {
  SupabaseRepository(
    this._client, {
    Clock? clock,
  }) : clock = clock ?? const SystemUtcClock();

  final sb.SupabaseClient _client;

  @override
  final Clock clock;

  /// listingId -> test_sessions.id
  final Map<String, String> _sessionIds = {};

  /// testerId (veya sessionId:day) -> checkpoints.id
  final Map<String, String> _checkpointIds = {};

  String? get _uid => _client.auth.currentUser?.id;

  @override
  Future<List<Listing>> fetchPool() async {
    try {
      final rows = await _client
          .from('listings')
          .select()
          .eq('is_paused', false)
          .order('created_at', ascending: false);
      final uid = _uid;
      return [
        for (final r in (rows as List<dynamic>))
          if (r is Map<String, dynamic> && r['owner_id'] != uid)
            _mapListing(r, isOwn: false),
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<DiscoverItem>> fetchDiscoverItems() async {
    final listings = await fetchPool();
    return [
      for (final l in listings)
        DiscoverItem(
          id: l.id,
          name: l.name,
          developer: l.developer,
          categoryKey: l.categoryKey,
          description: l.description,
          playStoreUrl: l.playUrl,
          remainingSlots:
              (l.totalSlots - l.filledSlots).clamp(0, l.totalSlots),
          totalSlots: l.totalSlots,
          rewardPoints: AppEconomy.discoverRewardPoints,
          iconIndex: l.iconIndex,
          colorIndex: l.colorIndex,
          iconUrl: l.iconUrl,
          iconAssetPath: l.iconAssetPath,
          iconBytes: l.iconBytes,
          isOwn: l.isOwn,
          testInstructions: l.testInstructions,
        ),
    ];
  }

  @override
  Future<List<Listing>> fetchMyListings() async {
    final uid = _uid;
    if (uid == null) return const [];
    try {
      final rows = await _client
          .from('listings')
          .select()
          .eq('owner_id', uid)
          .order('created_at', ascending: false);
      return [
        for (final r in (rows as List<dynamic>))
          if (r is Map<String, dynamic>) _mapListing(r, isOwn: true),
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> addMyListing(Listing listing) async {
    final uid = _uid;
    if (uid == null) throw const RepositoryFailure('error.authRequired');
    try {
      final packageName = _extractPackageName(listing.playUrl);
      final iconUrl = listing.iconUrl?.trim();
      final instructions = listing.testInstructions?.trim();
      await _client.from('listings').insert({
        'owner_id': uid,
        'title': listing.name,
        'package_name': packageName,
        'verification_mode': _modeToSql(listing.verificationMode),
        'pool_tier': listing.tier == ListingTier.paidV2 ? 'paid' : 'community',
        'reward_points': listing.reward,
        'target_slots': listing.totalSlots,
        'is_paused': listing.isPaused,
        if (iconUrl != null && iconUrl.startsWith('https://'))
          'icon_url': iconUrl,
        if (instructions != null && instructions.isNotEmpty)
          'test_instructions': instructions,
      });
    } on RepositoryFailure {
      rethrow;
    } on sb.PostgrestException catch (e) {
      throw RepositoryFailure('error.rpc', e.message);
    } catch (_) {
      throw const RepositoryFailure('error.network');
    }
  }

  @override
  Future<void> setMyListingPaused(String listingId,
      {required bool paused}) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _client
          .from('listings')
          .update({'is_paused': paused})
          .eq('id', listingId)
          .eq('owner_id', uid);
    } catch (_) {
      // Ağ hatasında arayüz akışı kırılmaz.
    }
  }

  @override
  Future<List<BetaGroup>> fetchGroups() async => const [];

  @override
  Future<BetaGroup?> joinGroup(String groupId, Listing myListing) async => null;

  @override
  Future<List<Tester>> fetchTesters(String listingId) async {
    try {
      final rows = await _client
          .from('test_sessions')
          .select('id, status, checkpoint_day, checkpoints(id, day, dhash, verification_decision, reason_code, reviewed_at)')
          .eq('listing_id', listingId);

      final out = <Tester>[];
      for (final raw in (rows as List<dynamic>)) {
        if (raw is! Map<String, dynamic>) continue;
        final sessionId = raw['id'] as String;
        final shortId = 'T-${sessionId.substring(0, 4).toUpperCase()}';
        final statusStr = (raw['status'] as String?) ?? 'active_wait';
        final status = switch (statusStr) {
          'grace_period' => TesterStatus.delayed,
          'forfeited' => TesterStatus.eliminated,
          _ => TesterStatus.active,
        };

        bool flagged = false;
        String? flagReasonKey;
        VerificationDecision? decision;
        String? dHash;
        int? pendingCp;

        final cps = (raw['checkpoints'] as List<dynamic>?) ?? const [];
        for (final cRaw in cps) {
          if (cRaw is! Map<String, dynamic>) continue;
          if (cRaw['reviewed_at'] == null &&
              cRaw['verification_decision'] == 'suspicious') {
            flagged = true;
            decision = VerificationDecision.suspicious;
            dHash = cRaw['dhash'] as String?;
            pendingCp = (cRaw['day'] as num?)?.toInt();
            flagReasonKey = 'verify.reason.${cRaw['reason_code'] ?? 'ocrLowText'}';
            _checkpointIds[shortId] = cRaw['id'] as String;
            break;
          }
        }

        out.add(Tester(
          id: shortId,
          status: status,
          flagged: flagged,
          flagReasonKey: flagReasonKey,
          verificationDecision: decision,
          dHash: dHash,
          pendingCheckpoint: pendingCp,
        ));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveTester(String listingId, Tester tester) async {
    // Sunucu tarafında testçi oturumları istemciden doğrudan yazılmaz;
    // onay/itiraz [reviewTesterSubmission] RPC'si ile yapılır.
  }

  @override
  Future<List<EscrowEvent>> reviewTesterSubmission(
    String listingId,
    Tester tester, {
    required bool approve,
  }) async {
    final cpId = _checkpointIds[tester.id];
    if (cpId == null) return const [];
    try {
      await _client.rpc('review_checkpoint', params: {
        'p_checkpoint_id': cpId,
        'p_approve': approve,
      });
      _checkpointIds.remove(tester.id);
      return [
        EscrowEvent(
          type: approve ? EscrowEventType.approved : EscrowEventType.objected,
          sessionId: listingId,
          checkpoint: tester.pendingCheckpoint,
        ),
      ];
    } on sb.PostgrestException catch (e) {
      throw RepositoryFailure('error.rpc', e.message);
    } catch (_) {
      throw const RepositoryFailure('error.network');
    }
  }

  @override
  Future<List<ActiveTest>> fetchActiveTests() async {
    final uid = _uid;
    if (uid == null) return const [];
    try {
      final rows = await _client
          .from('test_sessions')
          .select('id, listing_id, status, grace_used, checkpoint_day, started_at, listings(*), checkpoints(*)')
          .eq('tester_id', uid);

      final out = <ActiveTest>[];
      for (final raw in (rows as List<dynamic>)) {
        if (raw is! Map<String, dynamic>) continue;
        final listingRaw = raw['listings'];
        if (listingRaw is! Map<String, dynamic>) continue;

        final listing = _mapListing(listingRaw, isOwn: false);
        final sessionId = raw['id'] as String;
        _sessionIds[listing.id] = sessionId;

        final startedAt =
            DateTime.tryParse(raw['started_at'] as String? ?? '')?.toUtc() ??
                clock.now();
        final slices = EscrowEngine.distribute(listing.reward);
        final session = EscrowSession(
          id: listing.id,
          reward: listing.reward,
          joinedAt: startedAt,
          slices: slices,
        )
          ..evaluatedAt = clock.now()
          ..graceUsed = (raw['grace_used'] as bool?) ?? false
          ..state = _sqlToEscrowState(raw['status'] as String?);

        final active = ActiveTest(listing: listing, session: session);
        final cps = (raw['checkpoints'] as List<dynamic>?) ?? const [];
        for (final cRaw in cps) {
          if (cRaw is! Map<String, dynamic>) continue;
          final day = (cRaw['day'] as num?)?.toInt();
          if (day == null) continue;
          final slice = slices[day] ?? 0;
          final reviewed = cRaw['reviewed_at'] != null;
          final decision = _sqlToDecision(cRaw['verification_decision'] as String?);
          final subStatus = reviewed
              ? (decision == VerificationDecision.rejected
                  ? SubmissionStatus.objected
                  : SubmissionStatus.approved)
              : SubmissionStatus.pendingReview;
          session.submissions[day] = Submission(
            checkpoint: day,
            submittedAt: DateTime.tryParse(cRaw['created_at'] as String? ?? '')
                    ?.toUtc() ??
                clock.now(),
            points: slice,
            status: subStatus,
          );
          if (subStatus == SubmissionStatus.approved) {
            session.released += slice;
          }
          active.done[day] = CheckinEntry(
            day: day,
            crash: _sqlToCrash(cRaw['crash_reported'] as String?),
            feedback: (cRaw['feedback_text'] as String?) ?? '',
            dHash: cRaw['dhash'] as String?,
            verificationDecision: decision,
            reasonCode: _sqlToReason(cRaw['reason_code'] as String?),
          );
        }
        if (session.submissions.containsKey(1) && !session.isTerminal) {
          session.lockedRemaining =
              (listing.reward - session.released).clamp(0, listing.reward);
        }
        out.add(active);
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<ActiveTest> joinListing(Listing listing) async {
    try {
      final sessionId = await _client.rpc('join_test_session', params: {
        'p_listing_id': listing.id,
      });
      if (sessionId is String) {
        _sessionIds[listing.id] = sessionId;
      }
      final engine = EscrowEngine(clock);
      final session = engine.join(id: listing.id, reward: listing.reward);
      return ActiveTest(listing: listing, session: session);
    } on sb.PostgrestException catch (e) {
      throw RepositoryFailure('error.rpc', e.message);
    } catch (_) {
      throw const RepositoryFailure('error.network');
    }
  }

  @override
  Future<SubmitResult> submitCheckpoint(
    ActiveTest test,
    int checkpoint,
    CheckinEntry entry,
  ) async {
    final remoteSessionId = _sessionIds[test.id];
    if (remoteSessionId == null) {
      return const SubmitResult(
          accepted: false, rejection: SubmitRejection.terminal);
    }
    final decision = entry.verificationDecision ?? VerificationDecision.passed;
    final reason = entry.reasonCode ?? VerificationReasonCode.ok;
    try {
      await _client.rpc('submit_checkpoint', params: {
        'p_session_id': remoteSessionId,
        'p_day': checkpoint,
        'p_dhash': entry.dHash ?? '',
        'p_ocr_status': decision.name,
        'p_decision': decision.name,
        'p_reason_code': reason.name,
        'p_feedback_text': entry.feedback,
        'p_crash_reported': entry.crash.name,
      });
      final localEngine = EscrowEngine(clock);
      final result = localEngine.submitCheckpoint(test.session, checkpoint);
      if (result.accepted) test.done[checkpoint] = entry;
      return result;
    } on sb.PostgrestException catch (e) {
      throw RepositoryFailure('error.rpc', e.message);
    } catch (_) {
      throw const RepositoryFailure('error.network');
    }
  }

  @override
  Future<List<EscrowEvent>> leaveTest(ActiveTest test) async {
    final remoteSessionId = _sessionIds[test.id];
    if (remoteSessionId == null) return const [];
    try {
      await _client.rpc('leave_test_session', params: {
        'p_session_id': remoteSessionId,
      });
      return EscrowEngine(clock).leaveEarly(test.session);
    } on sb.PostgrestException catch (e) {
      throw RepositoryFailure('error.rpc', e.message);
    } catch (_) {
      throw const RepositoryFailure('error.network');
    }
  }

  @override
  Future<List<EscrowEvent>> tick() async {
    // Bakım RPC'si (`run_escrow_maintenance`) sunucuda zamanlanmış görev olarak çalışır;
    // istemci tarafı doğrudan puan/durum değiştirmez.
    return const [];
  }

  @override
  Future<Wallet> fetchWallet() async {
    final uid = _uid;
    if (uid == null) return Wallet();
    try {
      final row = await _client
          .from('users')
          .select('available_points, locked_points, trust_score')
          .eq('id', uid)
          .maybeSingle();
      if (row == null) return Wallet();
      return Wallet(
        available: (row['available_points'] as num?)?.toInt() ??
            AppEconomy.startingPoints,
        locked: (row['locked_points'] as num?)?.toInt() ?? 0,
        trust: (row['trust_score'] as num?)?.toInt(),
      );
    } catch (_) {
      return Wallet();
    }
  }

  @override
  Future<void> saveWallet(Wallet wallet) async {
    // Kasıtlı no-op: istemci `available_points`, `locked_points`, `trust_score`
    // ve `points_ledger` alanlarını doğrudan güncelleyemez (RLS + REVOKE).
  }

  @override
  Future<void> resetLocalData() async {
    _sessionIds.clear();
    _checkpointIds.clear();
  }

  @override
  Future<ReportResult> submitReport(ContentReport report) async {
    final uid = _uid;
    if (uid == null) return ReportResult.failed;
    try {
      await _client.from('content_reports').insert({
        'reporter_id': uid,
        'target_type': report.targetType.name,
        'target_id': report.targetId,
        'reason': report.reason.name,
        'details': report.details.trim(),
        'status': 'open',
      });
      return ReportResult.submitted;
    } on sb.PostgrestException catch (e) {
      if (e.code == '23505') return ReportResult.duplicate;
      return ReportResult.failed;
    } catch (_) {
      return ReportResult.failed;
    }
  }

  @override
  Future<List<AppNotificationItem>> fetchNotifications() async {
    final uid = _uid;
    if (uid == null) return const [];
    try {
      final rows = await _client
          .from('notifications')
          .select('id, channel, title, body, route, data, is_read, created_at')
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .limit(50);
      return (rows as List).cast<Map<String, dynamic>>().map((r) {
        final rawData = r['data'];
        final dataMap = rawData is Map
            ? rawData.map((k, v) => MapEntry(k.toString(), v.toString()))
            : const <String, String>{};
        return AppNotificationItem(
          id: r['id'].toString(),
          channel: NotificationChannel.fromWire(
            (r['channel'] as String?) ?? 'group',
          ),
          title: (r['title'] as String?) ?? '',
          body: (r['body'] as String?) ?? '',
          route: (r['route'] as String?) ?? 'discover',
          isRead: (r['is_read'] as bool?) ?? false,
          createdAt: DateTime.tryParse(r['created_at']?.toString() ?? '')
                  ?.toUtc() ??
              clock.now(),
          data: dataMap,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId)
          .eq('user_id', uid);
    } catch (_) {}
  }

  @override
  Future<void> markAllNotificationsRead() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', uid)
          .eq('is_read', false);
    } catch (_) {}
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    // `public.notifications` RLS politikası istemci DELETE yetkisini kasıtlı kapatır;
    // sunucuda okundu işaretlenir ve AppState yerel gizleme (soft-hide) uygular.
    await markNotificationRead(notificationId);
  }

  @override
  Future<void> clearAllNotifications() async {
    await markAllNotificationsRead();
  }

  @override
  Future<NotificationPreferences> fetchNotificationPreferences() async {
    final uid = _uid;
    if (uid == null) return const NotificationPreferences();
    try {
      final row = await _client
          .from('notification_preferences')
          .select('group_reminders, app_updates, campaigns')
          .eq('user_id', uid)
          .maybeSingle();
      if (row == null) return const NotificationPreferences();
      return NotificationPreferences(
        groupReminders: (row['group_reminders'] as bool?) ?? true,
        appUpdates: (row['app_updates'] as bool?) ?? true,
        campaigns: (row['campaigns'] as bool?) ?? true,
      );
    } catch (_) {
      return const NotificationPreferences();
    }
  }

  @override
  Future<void> saveNotificationPreferences(
      NotificationPreferences prefs) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _client.from('notification_preferences').upsert({
        'user_id': uid,
        'group_reminders': prefs.groupReminders,
        'app_updates': prefs.appUpdates,
        'campaigns': prefs.campaigns,
        'updated_at': clock.now().toIso8601String(),
      });
    } catch (_) {}
  }

  @override
  Future<void> registerPushToken({
    required String token,
    required String platform,
    required String appVersion,
  }) async {
    final uid = _uid;
    if (uid == null || token.trim().length < 20) return;
    try {
      await _client.from('push_tokens').upsert(
        {
          'user_id': uid,
          'fcm_token': token.trim(),
          'platform': platform,
          'app_version': appVersion,
          'updated_at': clock.now().toIso8601String(),
        },
        onConflict: 'fcm_token',
      );
    } catch (_) {}
  }

  @override
  Future<AppVersionConfig?> fetchAppVersionConfig() async {
    try {
      final row = await _client
          .from('app_config')
          .select(
              'latest_version, min_supported_version, release_notes, update_url')
          .eq('id', 1)
          .maybeSingle();
      if (row == null) return null;
      return AppVersionConfig(
        latestVersion: (row['latest_version'] as String?) ?? '0.1.0',
        minSupportedVersion:
            (row['min_supported_version'] as String?) ?? '0.1.0',
        releaseNotes: (row['release_notes'] as String?) ?? '',
        updateUrl: (row['update_url'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  // ---- Dönüştürücüler ----
  static final RegExp _packageNamePattern =
      RegExp(r'^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z0-9_]+)+$');

  static Listing _mapListing(Map<String, dynamic> r, {required bool isOwn}) {
    final pkg = (r['package_name'] as String?)?.trim() ?? '';
    if (!_packageNamePattern.hasMatch(pkg) ||
        pkg.toLowerCase().startsWith('com.example.')) {
      throw const RepositoryFailure('error.invalidPackageName');
    }
    final title = (r['title'] as String?) ?? pkg;
    return Listing(
      id: r['id'] as String,
      name: title,
      developer: isOwn ? '' : pkg,
      description: {'tr': title, 'en': title},
      categoryKey: 'cat.tools',
      reward: (r['reward_points'] as num?)?.toInt() ??
          AppEconomy.discoverRewardPoints,
      verificationMode: r['verification_mode'] == 'sdk_code'
          ? VerificationMode.sdkCode
          : VerificationMode.screenshotOcr,
      filledSlots: 0,
      totalSlots: (r['target_slots'] as num?)?.toInt() ??
          AppEconomy.groupTotalSeats,
      sizeMb: 12.0,
      groupUrl: 'https://groups.google.com',
      playUrl: 'https://play.google.com/apps/testing/$pkg',
      isOwn: isOwn,
      tier: r['pool_tier'] == 'paid' ? ListingTier.paidV2 : ListingTier.free,
      iconUrl: (r['icon_url'] as String?)?.trim(),
      testInstructions: (r['test_instructions'] as String?)?.trim(),
    );
  }

  static String _modeToSql(VerificationMode m) =>
      m == VerificationMode.sdkCode ? 'sdk_code' : 'screenshot_ocr';

  static String _extractPackageName(String playUrl) {
    final uri = Uri.tryParse(playUrl.trim());
    String? candidate;
    if (uri != null &&
        uri.scheme == 'https' &&
        uri.host == 'play.google.com') {
      if (uri.path == '/store/apps/details') {
        candidate = uri.queryParameters['id']?.trim();
      } else if (uri.path.startsWith('/apps/testing/')) {
        candidate =
            uri.path.substring('/apps/testing/'.length).split('/').first.trim();
      }
    }
    if (candidate == null ||
        !_packageNamePattern.hasMatch(candidate) ||
        candidate.toLowerCase().startsWith('com.example.')) {
      throw const RepositoryFailure('addApp.errPlayLinkRequired');
    }
    return candidate;
  }

  static EscrowState _sqlToEscrowState(String? s) => switch (s) {
        'pending_install' => EscrowState.pendingInstall,
        'active_wait' => EscrowState.activeWait,
        'checkpoint_open' => EscrowState.checkpointOpen,
        'grace_period' => EscrowState.gracePeriod,
        'forfeited' => EscrowState.forfeited,
        'completed' => EscrowState.completed,
        _ => EscrowState.activeWait,
      };

  static VerificationDecision _sqlToDecision(String? s) => switch (s) {
        'suspicious' => VerificationDecision.suspicious,
        'rejected' => VerificationDecision.rejected,
        _ => VerificationDecision.passed,
      };

  static CrashReport _sqlToCrash(String? s) => switch (s) {
        'crash' => CrashReport.crash,
        'freeze' => CrashReport.freeze,
        _ => CrashReport.none,
      };

  static VerificationReasonCode _sqlToReason(String? s) {
    for (final code in VerificationReasonCode.values) {
      if (code.name == s) return code;
    }
    return VerificationReasonCode.ok;
  }
}
