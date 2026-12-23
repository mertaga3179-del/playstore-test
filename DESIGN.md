# BetaKilit — Doğal Mobil Tasarım Kılavuzu (`DESIGN.md`)

Bu belge, `.agents/skills/mobile-design` ve Android Material 3 ilkeleri doğrultusunda BetaKilit'in kalıcı tasarım kurallarını tanımlar. Amaç; şablon ("AI slop") gradyan, gökkuşağı rozet ve her satırı çerçeveleyen kutu yığınlarından arındırılmış, sakin, okunaklı ve yerel Android hissi veren bir ürün dili korumaktır.

---

## 1. Renk Sistemi (Tek Vurgu, Nötr Yüzeyler)

Uygulama varsayılan olarak **nötr antrasit koyu tema** ile açılır; Ayarlar'dan **doğal açık tema**ya anında geçilebilir.

| Rol | Koyu Tema (Varsayılan) | Açık Tema | Kullanım |
|---|---|---|---|
| Zemin (`scaffold`) | `#121212` | `#F7F7F5` | Ana sayfa zemini, AppBar, açılış ekranı |
| İkincil yüzey (`surfaceCard`) | `#1A1A1A` | `#FFFFFF` | Gruplanmış bölümler, alt sayfalar, diyaloglar |
| Yükseltilmiş yüzey (`surfaceElevated`) | `#222222` | `#EFEFEA` | Giriş alanları, pasif çipler, küçük rozet zemini |
| İnce ayırıcı (`borderSubtle`) | `#2A2A2A` | `#E6E6E2` | `HairlineDivider` (1px yatay ayırıcı) |
| Birincil metin (`textPrimary`) | `#EDEDED` | `#161614` | Başlıklar, ana satır metinleri (saf `#FFF` kullanılmaz) |
| İkincil metin (`textSecondary`) | `#9E9E9E` | `#5F5F5B` | Alt başlıklar, açıklamalar, zaman bilgileri |
| Soluk metin (`textMuted`) | `#6E6E6E` | `#8A8A84` | İpucu metni, pasif oklar/ikonlar |
| Tek ana vurgu (`accent`) | `#22C55E` | `#15803D` | Birincil buton, aktif sekme göstergesi, odak kenarlığı |
| Vurgu üzeri metin (`onAccent`) | `#071D0F` | `#FFFFFF` | WCAG AA/AAA kontrastlı buton yazısı |

### Anlamsal Durum Renkleri (Sadece Nokta / İkon / Kısa Yazı)
- **Başarı:** `#22C55E` (koyu) / `#15803D` (açık)
- **Uyarı / İnceleme:** `#EAB308` (koyu) / `#B45309` (açık)
- **Hata / Ceza:** `#F87171` (koyu) / `#DC2626` (açık)
- **Kural:** Durum renkleri hiçbir zaman tüm kartı, dev bir şeridi veya arka planı boyamak için kullanılmaz; yalnızca `StatusDot` (8dp nokta), ince ikon veya kısa durum metninde yer alır.

---

## 2. Tipografi Hiyerarşisi (Material 3 / Roboto)

- Sistem yazı tipi (`Roboto`) kullanılır; harici ağır font paketi eklenmez.
- Sayfa başlığı (`titleLarge`): `22–24sp`, SemiBold (`w600`), `-0.3` tracking.
- Satır / kart başlığı (`titleMedium`): `15–16sp`, SemiBold (`w600`), `maxLines: 1`, `TextOverflow.ellipsis`.
- Gövde metni (`bodyMedium`): `14sp`, Regular (`w400`), `1.45` satır yüksekliği.
- İkincil bilgi (`bodySmall`): `13sp`, `textSecondary`.
- Tüm puan, gün ve oran değerlerinde `FontFeature.tabularFigures()` (`kMono`) kullanılır.
- Kelime ortası kırılma (`destek@example.co / m`) ve tek başına alt satıra düşen sözcükler yasaktır.

---

## 3. Yerleşim, Boşluk ve Dokunma Psikolojisi

- **8dp taban ızgarası:** Yatay kenar boşluğu `16–20dp`; kutu-içinde-kutu yerine `ListRow` + `HairlineDivider` (`Divider(height: 1)`) kullanılır.
- **Dokunma hedefi:** Tüm etkileşimli öğeler en az `48dp × 48dp`, birincil aksiyonlar `50–52dp` yüksekliğinde ve başparmak bölgesinde (ekran altı / sabit alt çubuk) konumlanır.
- **Hedefler arası boşluk:** Yan yana butonlar veya ikonlar arasında en az `8–12dp` boşluk bulunur.
- **Alt gezinme:** En fazla 4 sekme, her zaman etiketli, aktif sekmede sakin vurgu ikonu/metni.

---

## 4. Açılış Hızı ve Performans Kuralları

- Android açılış ekranı (`launch_background.xml`) `#121212` zemin üzerinde küçük, hafif bir vektör işaret taşır; beyaz açılış flaşı olmaz.
- `runApp()` öncesinde ağ isteği, `Supabase.initialize`, bildirim kurulumu veya zaman dilimi yüklemesi gibi engelleyici işlemler çalıştırılmaz; ikincil başlatmalar ilk kareden sonra arka planda güvenli `try/catch` ile yürütülür.

---

## 5. Ekonomi ve Ürün Dili Tutarlılığı

- Tüm puan, kontenjan, grup ve ceza sabitleri tek merkezde (`lib/core/economy/app_economy.dart`) tutulur.
- Arayüzde `dHash`, `Hamming`, `OCR`, `SDK`, `MockAuthRepository`, `Aşama 2`, `example.com`, `T-9012` gibi teknik veya geliştirici artıkları gösterilmez.
- Fiyatlandırma, abonelik planı veya rakip terminoloji kullanılmaz.
