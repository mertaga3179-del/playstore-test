/// Opsiyonel reklam soyutlaması (V2 / AdMob entegrasyon kancası).
/// `AppConfig.adsEnabled == false` olduğu sürece [DisabledAdService] kullanılır
/// ve arayüzde hiçbir reklam elemanı gösterilmez.
abstract class AdService {
  bool get isEnabled;

  Future<void> init();

  /// Reklam kapalıysa her zaman `false` döner.
  Future<bool> showRewardedAd();
}

class DisabledAdService implements AdService {
  const DisabledAdService();

  @override
  bool get isEnabled => false;

  @override
  Future<void> init() async {}

  @override
  Future<bool> showRewardedAd() async => false;
}
