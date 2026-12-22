# BetaKilit — Google Play Console Yayın Hazırlık Paketi

Bu belge, Play Console mağaza girişi, Veri Güvenliği (Data Safety), Uygulama Erişimi (App Access) ve yayın öncesi son adımlar için hazır taslak içerir.

---

## 1. Mağaza Metni Taslakları (Politika Uyumlu QA Dili)

> Not: Metinlerde "karşılıklı indirme", "puan kasma" veya "garanti yorum" ifadeleri kesinlikle kullanılmaz.

### Türkçe (TR)
- **Uygulama Adı:** BetaKilit — Kapalı Beta QA
- **Kısa Açıklama (76 karakter / sınır 80):**
  `14 günlük Google Play kapalı beta testleri için düzenli QA ve geri bildirim.`
- **Tam Açıklama:**
  BetaKilit, bağımsız Android geliştiricilerinin Google Play 14 günlük kapalı test sürecini düzenli ve izlenebilir biçimde yürütmesi için tasarlanmış bir Kapalı Beta QA ve Geri Bildirim platformudur.

  Öne çıkan özellikler:
  - 14 günlük yapılandırılmış QA takibi (Gün 1, 4, 7, 11 ve 14 kontrolleri)
  - Gün 7 ve Gün 14'te çökme/donma bildirimi ve yazılı kullanıcı geri bildirimi
  - Cihaz içi algısal özet (dHash) ve zaman damgası doğrulaması (ham ekran görüntüsü kalıcı saklanmaz)
  - 14. gün sonunda Play Console üretim erişimi başvurusuna hazır TR/EN QA özet raporu
  - Topluluk güvenliği için tek tıkla içerik bildirimi ve uygulama içi kalıcı hesap silme

### İngilizce (EN)
- **App Name:** BetaKilit — Closed Beta QA
- **Short Description (76 chars / limit 80):**
  `Structured QA and real tester feedback for 14-day Google Play closed betas.`
- **Full Description:**
  BetaKilit is a Closed Beta QA & Feedback platform built for independent Android developers running Google Play's 14-day closed testing requirement.

  Key features:
  - Structured 14-day QA checkpoints (Day 1, 4, 7, 11, and 14)
  - Crash/freeze reporting and written tester feedback on Day 7 and Day 14
  - On-device perceptual hash (dHash) and timestamp checks (raw screenshots are never stored permanently)
  - Exportable TR/EN Closed Beta QA Summary ready for Play Console production access reviews
  - Built-in content reporting for community safety and permanent in-app account deletion

---

## 2. Veri Güvenliği (Data Safety) Kontrol Tablosu

| Veri Kategorisi | Toplanıyor / İşleniyor mu? | Amaç ve Notlar |
|---|---|---|
| E-posta adresi & görünen ad | **Evet** (Supabase canlı modda) | Hesap oluşturma, giriş ve hesap yönetimi |
| Doğrulama özeti (64-bit dHash, karar, zaman damgası) | **Evet** | Tekrar görsel/hata tespiti; **ham ekran görüntüsü kalıcı saklanmaz**, geçici kanıt 48 saatte silinir |
| QA geri bildirim metni ve çökme/donma seçimi | **Evet** | Geliştiriciye 14 günlük kapalı beta QA raporu sunma |
| İçerik şikâyet kayıtları (`content_reports`) | **Evet** | Topluluk güvenliği ve moderasyon |
| Cihaz bütünlük özeti (Play Integrity + `device_hash`) | **İsteğe bağlı (üretimde)** | Sahtecilik önleme (1 fiziksel cihaz = 1 aktif testçi) |
| Konum verisi | **Hayır** | İstenmez ve toplanmaz |
| Rehber / Arama / SMS | **Hayır** | İstenmez ve toplanmaz |
| Tüm galeri tarama / depolama erişimi | **Hayır** | Yalnızca kullanıcının seçtiği dosya Android Photo Picker ile okunur |
| Kurulu uygulama listesi (`QUERY_ALL_PACKAGES` / `UsageStats`) | **Hayır** | İstenmez ve toplanmaz |
| Reklam Kimliği (Advertising ID) | **Hayır** (`ADS_ENABLED=false`) | Reklam kapalıyken reklam SDK'sı ve kimliği kullanılmaz |

- **Veri aktarımı şifreli mi?** Evet (HTTPS/TLS — Supabase canlı modda).
- **Kullanıcı hesap/veri silme talebinde bulunabilir mi?** Evet: Uygulama içi **Rapor > Ayarlar > Hesabı Sil** ve web sayfası (`docs/delete-account.html`).

---

## 3. Uygulama Erişimi (App Access) — İnceleme Hesabı Şablonu

Play Console > **Uygulama İçeriği > Uygulama Erişimi** alanına canlı Supabase bağlandıktan sonra aşağıdaki şablonu gerçek test hesabı bilgileriyle doldurun (şifreyi koda veya git reposuna yazmayın):

- **Erişim türü:** Uygulamanın tüm veya bazı bölümleri kısıtlıdır (oturum açma gerektirir).
- **Test hesabı e-postası:** `<PLAY_REVIEW_TEST_EMAIL>` (canlı Supabase Auth üzerinde önceden oluşturulmuş demo hesap)
- **Test hesabı şifresi:** `<PLAY_REVIEW_TEST_PASSWORD>`
- **İnceleme talimatı (EN):**
  `Sign in with the provided email and password. You can browse closed beta listings on Discover, join a test, inspect verification and QA flows, report content, and test Settings including Privacy Policy, Terms, and Delete Account.`

---

## 4. Yayın Öncesi Son Kontrol Listesi

1. **Benzersiz `applicationId`:** `android/app/build.gradle.kts` içindeki `applicationId` (`com.betakilit.betakilit`) değerini Play Console'a ilk yüklemeden önce kesinleştirin.
2. **Release Keystore:** Upload keystore üretin (`keytool -genkey ...`), `android/key.properties.example` dosyasını `android/key.properties` olarak kopyalayıp doldurun (git'e eklemeyin).
3. **Yasal Web Sayfaları (`docs/`):** `docs/index.html`, `docs/privacy.html`, `docs/terms.html` ve `docs/delete-account.html` sayfalarını GitHub Pages veya Vercel'de yayınlayın; placeholder `destek@example.com` adresini gerçek destek e-postanızla güncelleyin.
4. **Supabase Kurulumu:** `supabase/schema.sql` ardından `supabase/moderation_patch.sql` dosyalarını Supabase SQL Editor'de çalıştırın; `verify-integrity` Edge Function gizli anahtarlarını tanımlayın.
5. **Debug APK Testi (GitHub Actions):** `.github/workflows/build-android.yml` üzerinden `betakilit-debug-apk` çıktısını indirip fiziksel Android cihazda ekran görüntüsü seçici, ML Kit OCR, bildirimler ve şikâyet/silme akışlarını test edin.
6. **Release AAB Üretimi:** İmzalama tamamlandığında Play Console Dahili Test (Internal Testing) kanalına yüklemek için:
   ```bash
   flutter build appbundle --release --dart-define-from-file=.env
   ```
   *(Play Integrity'yi yerel debug APK yerine Play App Signing + Dahili Test kanalından indirilen derlemede doğrulayın.)*
