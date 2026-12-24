import '../core/services/clock.dart';
import '../core/services/escrow_engine.dart';
import '../models/models.dart';

/// Veri katmanı sözleşmesi. Aşama 2'de Supabase uygulaması bu arayüzü
/// uygulayacak; puan/durum kuralları [EscrowEngine] ile aynı kalır.
abstract class Repository {
  Clock get clock;

  Future<List<Listing>> fetchPool();
  Future<List<DiscoverItem>> fetchDiscoverItems();
  Future<List<Listing>> fetchMyListings();
  Future<void> addMyListing(Listing listing);
  Future<void> setMyListingPaused(String listingId, {required bool paused});

  Future<List<BetaGroup>> fetchGroups();
  Future<BetaGroup?> joinGroup(String groupId, Listing myListing);

  Future<List<Tester>> fetchTesters(String listingId);
  Future<void> saveTester(String listingId, Tester tester);

  /// Geliştiricinin şüpheli gönderim için onay/itiraz kararını [EscrowEngine]
  /// üzerinde uygular.
  Future<List<EscrowEvent>> reviewTesterSubmission(
    String listingId,
    Tester tester, {
    required bool approve,
  });

  Future<List<ActiveTest>> fetchActiveTests();
  Future<ActiveTest> joinListing(Listing listing);
  Future<SubmitResult> submitCheckpoint(
      ActiveTest test, int checkpoint, CheckinEntry entry);
  Future<List<EscrowEvent>> leaveTest(ActiveTest test);

  /// Saat ilerledikten sonra tüm aktif oturumları değerlendirir.
  Future<List<EscrowEvent>> tick();

  Future<Wallet> fetchWallet();
  Future<void> saveWallet(Wallet wallet);

  /// Hesap silme işleminde yerel oturum ve bakiye verilerini sıfırlar.
  Future<void> resetLocalData();

  /// Topluluk güvenliği (UGC) şikâyet kaydı gönderir.
  Future<ReportResult> submitReport(ContentReport report);

  /// Uygulama içi bildirim kutusu kayıtlarını getirir.
  Future<List<AppNotificationItem>> fetchNotifications();
  Future<void> markNotificationRead(String notificationId);
  Future<void> markAllNotificationsRead();
  Future<void> deleteNotification(String notificationId);
  Future<void> clearAllNotifications();

  /// Kanal bazlı bildirim tercihleri (`notification_preferences`).
  Future<NotificationPreferences> fetchNotificationPreferences();
  Future<void> saveNotificationPreferences(NotificationPreferences prefs);

  /// Cihazın FCM token kaydını sunucuya bildirir (`push_tokens`).
  Future<void> registerPushToken({
    required String token,
    required String platform,
    required String appVersion,
  });

  /// Sunucudan güncel/minimum sürüm yapılandırmasını getirir (`app_config`).
  Future<AppVersionConfig?> fetchAppVersionConfig();
}
