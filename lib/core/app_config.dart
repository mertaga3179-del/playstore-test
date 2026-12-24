import 'package:flutter/foundation.dart' show kReleaseMode;

import 'economy/app_economy.dart';

/// Tek noktadan uygulama ve ortam yapılandırması (`--dart-define` uyumlu).
/// Adı değiştirmek için yalnızca [appName] yeterli.
class AppConfig {
  AppConfig._();

  static const String appName = 'BetaKilit';
  static const String appVersion =
      String.fromEnvironment('APP_VERSION', defaultValue: '0.1.0');

  static const int minFeedbackChars = 20;
  static const int minSlotTarget = AppEconomy.groupTotalSeats;
  static const int maxSlotTarget = AppEconomy.groupTotalSeats;

  // ---- Ortam Değişkenleri (`--dart-define` / `--dart-define-from-file=.env`) ----
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String appEnv =
      String.fromEnvironment('APP_ENV', defaultValue: 'development');
  static const String _playIntegrityRaw = String.fromEnvironment(
    'PLAY_INTEGRITY_ENABLED',
    defaultValue: 'false',
  );
  static const String _adsEnabledRaw = String.fromEnvironment(
    'ADS_ENABLED',
    defaultValue: 'false',
  );

  static bool get playIntegrityEnabled =>
      _playIntegrityRaw.trim().toLowerCase() == 'true';

  /// Varsayılan `false`: kapalıyken arayüzde hiçbir reklam öğesi gösterilmez.
  static bool get adsEnabled =>
      _adsEnabledRaw.trim().toLowerCase() == 'true';

  /// Üretim / release modunda Play Integrity bypass asla açılamaz.
  static bool isProductionMode({
    bool releaseMode = kReleaseMode,
    String env = appEnv,
  }) =>
      releaseMode || env.trim().toLowerCase() == 'production';

  /// Verilen Supabase URL + ANON_KEY çifti geçerli mi (birim testleri için açık).
  static bool isValidSupabaseConfig({
    required String url,
    required String anonKey,
  }) {
    final cleanUrl = url.trim();
    final cleanKey = anonKey.trim();
    if (cleanUrl.isEmpty || cleanKey.isEmpty) return false;
    final uri = Uri.tryParse(cleanUrl);
    if (uri == null) return false;
    return uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        !cleanUrl.contains(' ');
  }

  static bool get isSupabaseConfigured => isValidSupabaseConfig(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );

  // ---- Yasal ve Destek Sabitleri (opsiyonel `--dart-define` ile ezilebilir) ----
  // TODO(Release): Yayın öncesi canlı destek ve yasal sayfa adreslerini tanımlayın.
  static const String _envSupportEmail = String.fromEnvironment('SUPPORT_EMAIL');
  static const String _envPrivacyUrl =
      String.fromEnvironment('PRIVACY_POLICY_URL');
  static const String _envTermsUrl = String.fromEnvironment('TERMS_URL');
  static const String _envDeletionUrl =
      String.fromEnvironment('ACCOUNT_DELETION_INFO_URL');

  static const String supportEmail =
      _envSupportEmail != '' ? _envSupportEmail : 'destek@example.com';
  static const String privacyPolicyUrl =
      _envPrivacyUrl != '' ? _envPrivacyUrl : 'https://example.com/privacy';
  static const String termsUrl =
      _envTermsUrl != '' ? _envTermsUrl : 'https://example.com/terms';
  static const String accountDeletionInfoUrl = _envDeletionUrl != ''
      ? _envDeletionUrl
      : 'https://example.com/account-deletion';

  /// Yer tutucu (`example.com` veya boş) değerleri kullanıcı arayüzünden gizlemek için.
  static bool isConfiguredPublicValue(String value) {
    final clean = value.trim().toLowerCase();
    return clean.isNotEmpty && !clean.contains('example.com');
  }
}
