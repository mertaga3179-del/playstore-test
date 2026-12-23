# BetaKilit — Tasarım Sistemi Kılavuzu (`DESIGN.md`)

Bu belge, `design_ref/betakilit_prototype.html` referans prototipinden birebir çıkarılan **Koyu Arduvaz** (varsayılan koyu tema) ve **Açık Seramik** (açık tema) görsel dilini tanımlar.

---

## 1. Renk Sistemi (`AppColors` `ThemeExtension`)

| Rol | Koyu Arduvaz (Varsayılan) | Açık Seramik | Kullanım |
|---|---|---|---|
| Açılış zemini (`splashBg`) | `#070A12` | `#070A12` | Android `launch_bg` ve kalkan/kilit açılış animasyonu |
| Ana zemin (`scaffold`) | `#090C14` | `#F2F5FA` | Sayfa zemini, AppBar |
| Kart yüzeyi (`surfaceCard`) | `#121723` | `#FFFFFF` | Yükseltilmiş kartlar, arama kutusu, bakiye kapsülü |
| İkincil yüzey (`surfaceElevated`) | `#1B2233` | `#F1F5F9` | İstatistik kutuları, segment zemini, ikincil buton |
| İz / çubuk zemini (`surfaceTrack`) | `#222B40` | `#E2E8F0` | İlerleme çubuğu ve dairesel halka tabanı |
| Opak alt sayfa (`surfaceOpaque`) | `#141A28` | `#FFFFFF` | `ModalBottomSheet` ve sabit alt çubuk (`Colors.black54` karartma) |
| Buzlu alt bar (`navBg`) | `rgba(15, 20, 32, 0.82)` | `rgba(255, 255, 255, 0.86)` | `BackdropFilter(sigma: 18)` 4 sekmeli yüzen alt navigasyon |
| İnce kenarlık (`borderSubtle`) | `rgba(255,255,255,0.08)` | `#E2E8F0` | Kart çerçevesi ve ince ayırıcı |
| Güçlü kenarlık (`borderStrong`) | `rgba(255,255,255,0.14)` | `#CBD5E1` | Alt bar, bakiye kapsülü, modal üst kenar |
| Birincil metin (`textPrimary`) | `#F8FAFC` | `#0F172A` | Ekran başlıkları, kart başlıkları |
| Gövde metni (`textBody`) | `#CBD5E1` | `#334155` | Açıklama metinleri |
| İkincil metin (`textSecondary`) | `#8B97AD` | `#64748B` | Alt başlıklar, kategori, pasif sekme |
| Soluk metin (`textMuted`) | `#64748B` | `#94A3B8` | Yardımcı notlar, pasif ikon |
| Ana vurgu (`accent` · İndigo) | `#6366F1` | `#4F46E5` | Ana buton (`#6366F1 → #4F46E5`), aktif sekme kapsülü |
| Başarı / Ödül (`statusSuccess` · Zümrüt) | `#10B981` | `#059669` | Puan ödül rozetleri, tamamlanan adımlar, zümrüt buton |
| Uyarı / Devam (`statusWarn` · Kehribar) | `#F59E0B` | `#D97706` | Devam eden adım rozetleri, erken dönüş uyarısı |
| Hata / Çıkış (`statusError` · Mercan) | `#F43F5E` | `#E11D48` | Hata metinleri, kısıtlı kademe, çıkış aksiyonu |

---

## 2. Köşe Yarıçapları, Gölge ve Derinlik

- **Ana kart (`.card`):** `20dp`, `1px` `borderSubtle`, yumuşak gölge (`blur: 30 / -12` koyu, `blur: 24 / -10` açık).
- **Günlük hedef kahraman kartı:** `22dp`, `#1E1B4B → #151C32 → #0F172A` (koyu) / `#4338CA → #3730A3 → #1E1B4B` (açık).
- **Uygulama kartı:** `18dp`, `48×48` (`14dp` köşeli) gradyanlı uygulama rozeti (`Hero` ile detaydaki `64×64` `18dp` rozete geçiş).
- **Butonlar:** `14dp`, minimum `48dp` yükseklik.
- **Arama kutusu:** `15dp`; filtre çipleri `999dp` kapsül.
- **Buzlu alt navigasyon:** `22dp` yüzen kapsül, `16dp` kayan aktif sekme göstergesi, `SafeArea(top: false)`.
- **Opak alt sayfalar (`ModalBottomSheet`):** üst `28dp` köşe, opak `surfaceOpaque` yüzey, `Colors.black54` karartma, `40×4` sürükleme tutamacı.

---

## 3. Tipografi, Dokunma ve Doğrulama İlkeleri

- Sayı, puan, sayaç ve oran değerlerinin tamamında `FontFeature.tabularFigures()` (`kMono`) kullanılır.
- Tüm etkileşimli öğelerde en az `48dp` dokunma alanı ve `SafeArea` korunur; Android gesture / 3 tuşlu navigasyon çubuğu altında buton kalmaz.
- Açılış animasyonu (`BetaSplashScreen`): kalkan çizimi → kilit açılışı → onay tiki (~0.95 sn, 60fps `CustomPainter`) ardından ana ekrana yumuşak `Fade + Slide` geçiş; `runApp()` öncesi engelleyici işlem yapılmaz.
- **6/10 Ekonomi tek kaynak:** Tüm rakamlar yalnızca `lib/core/economy/app_economy.dart` üzerinden okunur.
- **Gerçek yaşam döngüsü ölçümü:** Keşfet 2. adım 30 sn sayacı uygulama içinde kendi kendine akmaz; yalnızca `paused → resumed` dışarıda geçen gerçek süre ölçülür.
