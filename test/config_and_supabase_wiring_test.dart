import 'package:betakilit/core/app_config.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig.isSupabaseConfigured', () {
    test('boş veya geçersiz URL / anahtar durumunda false döner', () {
      expect(
        AppConfig.isValidSupabaseConfig(url: '', anonKey: ''),
        isFalse,
      );
      expect(
        AppConfig.isValidSupabaseConfig(
          url: 'https://demo.supabase.co',
          anonKey: '',
        ),
        isFalse,
      );
      expect(
        AppConfig.isValidSupabaseConfig(
          url: 'http://demo.supabase.co',
          anonKey: 'anon-key-placeholder',
        ),
        isFalse,
      );
      expect(
        AppConfig.isValidSupabaseConfig(
          url: 'https://',
          anonKey: 'anon-key-placeholder',
        ),
        isFalse,
      );
      expect(
        AppConfig.isValidSupabaseConfig(
          url: 'https://bad host.supabase.co',
          anonKey: 'anon-key-placeholder',
        ),
        isFalse,
      );
    });

    test('geçerli https URL ve boş olmayan anon anahtarla true döner', () {
      expect(
        AppConfig.isValidSupabaseConfig(
          url: 'https://projref.supabase.co',
          anonKey: 'example-anon-key-token',
        ),
        isTrue,
      );
    });

    test('varsayılan test ortamında --dart-define yoksa false olur', () {
      expect(AppConfig.isSupabaseConfigured, isFalse);
    });
  });

  group('Çift modlu başlatma (bootstrapApp)', () {
    test('Supabase yapılandırması yokken ağ çağrısı olmadan mock modunda açılır',
        () async {
      final boot = await bootstrapApp(
        prefsOverride: InMemoryPreferencesStore(),
        clockOverride: FakeClock(DateTime.utc(2026, 5, 1, 10)),
        isProductionOverride: false,
      );

      expect(boot.usingSupabase, isFalse);
      expect(boot.state.repo, isA<MockRepository>());
      expect(boot.state.auth, isA<MockAuthRepository>());
      expect(boot.state.pool, isNotEmpty);
    });

    test('üretim/release modunda PLAY_INTEGRITY_ENABLED=false olsa bile bypass kapalı kalır',
        () async {
      final boot = await bootstrapApp(
        prefsOverride: InMemoryPreferencesStore(),
        clockOverride: FakeClock(DateTime.utc(2026, 5, 1, 10)),
        isProductionOverride: true,
      );

      final verdict = await boot.integrity.verifyDevice(nonce: 'release-nonce');
      expect(verdict.meetsDeviceIntegrity, isFalse);
      expect(verdict.isBypassed, isFalse);
      expect(verdict.reasonCode, 'release_bypass_blocked');
    });
  });
}
