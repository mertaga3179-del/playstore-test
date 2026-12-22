# BetaKilit — Kurulum Rehberi

Bu rehber, yerel geliştirme ortamından Supabase + Google Play Integrity aşamasına geçerken yapılacak adımları özetler.

## 1. Yerel Çalıştırma (Anahtarsız)
Uygulama varsayılan olarak `MockRepository`, `FakeClock`, `MockOcrProvider` ve `MockPlayIntegrityService` ile çalışır. Hiçbir API anahtarı olmadan hemen çalıştırılabilir:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## 2. Ortam Değişkenleri (`.env` ve `--dart-define`)
1. Kök dizindeki `.env.example` dosyasını `.env` adıyla kopyalayın.
2. Değerleri doldurun (`.env` dosyası `.gitignore` içindedir, git'e gönderilmez):
   - `SUPABASE_URL`: Supabase Proje URL'si (`https://<ref>.supabase.co`)
   - `SUPABASE_ANON_KEY`: Supabase `anon` public anahtarı
   - `APP_ENV`: Yerelde `development`, yayında `production`
   - `PLAY_INTEGRITY_ENABLED`: Dahili test / üretim kanalında `true`
3. İsteğe bağlı olarak `SUPPORT_EMAIL`, `PRIVACY_POLICY_URL`, `TERMS_URL`, `ACCOUNT_DELETION_INFO_URL` değerlerini de `.env` içine ekleyebilirsiniz.
4. Anahtarlarla çalıştırmak için:
   ```bash
   flutter run --dart-define-from-file=.env
   ```
   `SUPABASE_URL` veya `SUPABASE_ANON_KEY` verilmezse uygulama hiçbir ağ çağrısı yapmadan otomatik olarak yerel Mock modunda açılır.

## 3. Supabase Veritabanı Şeması (`supabase/schema.sql`)
1. Supabase Dashboard > **SQL Editor** ekranını açın.
2. `supabase/schema.sql` dosyasının içeriğini yapıştırıp **Run** ile çalıştırın.
3. Bu betik 5 tabloyu (`users`, `listings`, `test_sessions`, `checkpoints`, `points_ledger`), indeksleri, RLS politikalarını ve UTC sunucu saatli RPC fonksiyonlarını oluşturur.
4. Zamanlanmış bakım için **pg_cron** veya Supabase Scheduled Function ile periyodik olarak şu RPC'leri çağırın:
   - `select public.run_escrow_maintenance();` (saatlik önerilir)
   - `select public.cleanup_expired_evidence();` (günlük önerilir)

## 4. Play Integrity Edge Function Yükleme
1. Supabase CLI ile giriş yapın ve projeye bağlanın:
   ```bash
   supabase login
   supabase link --project-ref <PROJECT_REF>
   ```
2. Gizli değişkenleri sunucuya tanımlayın (koda gömmeyin):
   ```bash
   supabase secrets set GOOGLE_PLAY_PACKAGE_NAME=com.betakilit.betakilit
   supabase secrets set GOOGLE_SERVICE_ACCOUNT_JSON='<service-account-json>'
   ```
3. Fonksiyonu yükleyin:
   ```bash
   supabase functions deploy verify-integrity
   ```
4. `supabase/functions/verify-integrity/index.ts` içindeki `TODO` bölümlerinde Google Cloud OAuth2 token değişimi ve `users.device_hash` çakışma kontrolünü tamamlayın.

## 5. Play Integrity Test Notu (Önemli)
- `MockPlayIntegrityService` üretim/release derlemesinde (`kReleaseMode` veya `isProduction: true`) bypass'a kesinlikle izin vermez.
- Gerçek Google Play Integrity (`MEETS_DEVICE_INTEGRITY`) **yerel debug APK** üzerinde doğru sonuç vermez.
- Test etmek için uygulamayı **Google Play App Signing** ile imzalayıp Play Console > **Dahili Test (Internal Testing)** kanalına yükleyin ve o kanaldan indirdiğiniz derleme üzerinde doğrulayın.

## 6. Hesap Silme (Supabase RPC & Play Console Web Sayfası)
- `supabase/schema.sql` içindeki `delete_my_account()` RPC'si çağıran kullanıcının aktif oturumlarını kapatıp slotları boşaltır ve kişisel/geçici verileri temizler. `auth.users` kaydının tamamen silinmesi için `service_role` kullanan bir Edge Function (`supabase.auth.admin.deleteUser`) ekleyin.
- Google Play Veri Güvenliği gereği uygulama dışından da hesap silme talebi alınabilmesi için `docs/delete-account.html` sayfasını yayınlayıp URL'sini `ACCOUNT_DELETION_INFO_URL` ve Play Console'a girin.

## 7. Statik Yasal Web Sayfalarını Yayınlama (`docs/`)
- `docs/privacy.html`, `docs/terms.html` ve `docs/delete-account.html` dış kütüphanesiz statik HTML dosyalarıdır.
- GitHub repo **Settings > Pages > Source: Deploy from a branch (`main` / `/docs`)** veya Vercel ile ücretsiz yayınlayıp canlı URL'leri `--dart-define` veya `lib/core/app_config.dart` içine girin.

## 8. GitHub Actions ile APK Derleme ve İndirme
- `.github/workflows/build-android.yml` her `main` push'unda ve **Actions > Build Android APK > Run workflow** ile elle çalışır.
- İsteğe bağlı olarak repo **Settings > Secrets and variables > Actions** içine `SUPABASE_URL` ve `SUPABASE_ANON_KEY` ekleyebilirsiniz (boş bırakılırsa yerel Mock modunda derlenir).
- Derleme bitince ilgili iş akışı sayfasının altındaki **Artifacts > `betakilit-debug-apk`** bağlantısından APK'yı indirebilirsiniz.

## 9. Play Store Release AAB İmzalama ve `applicationId`
1. Google Play'e ilk kez yüklemeden önce `android/app/build.gradle.kts` içindeki `applicationId` (`com.betakilit.betakilit`) değerini kesinleştirin (ilk yayından sonra değiştirilemez).
2. Upload keystore oluşturun (`keytool -genkey -v -keystore upload-keystore.jks ...`) ve `android/key.properties.example` dosyasını `android/key.properties` adıyla kopyalayıp doldurun (`.gitignore` içinde korunur, git'e gönderilmez).
3. Play Store için imzalı AAB üretin:
   ```bash
   flutter build appbundle --release --dart-define-from-file=.env
   ```
