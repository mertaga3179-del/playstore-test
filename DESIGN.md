# BetaKilit — Tasarım Sistemi (Obsidyen Grafit & Sıcak Seramik)

Bu belge BetaKilit Android uygulamasının kalıcı görsel ve hareket kurallarını tanımlar.
Amaç: Göz yormayan, yüksek kontrastlı, yapay zeka şablonu (lacivert/mor/neon gradyan ve kutu-içinde-kutu) izi taşımayan şık ve sade bir geliştirici ürünü.

## 1. Renk Paleti

### Koyu Tema — Obsidyen Grafit (Varsayılan)
- **Zemin (`scaffold` / `splashBg`):** `#0E0E10`
- **Yüzey (`surfaceCard` / `surfaceOpaque`):** `#16161A`
- **İkincil yüzey (`surfaceElevated`):** `#1F1F24`
- **İnce çizgi (`borderSubtle`):** `#29292F` (`1px`, üst kenarda opsiyonel `white %5` ışık çizgisi; neon glow yok)
- **Metin:** Birincil `#F5F5F7` · İkincil `#98989F` · Üçüncül `#63636A`
- **Birincil buton:** Düz `#F5F5F7` zemin + `#0E0E10` kalın yazı (gradyan ve mor/indigo yok)

### Açık Tema — Sıcak Seramik
- **Zemin (`scaffold` / `splashBg`):** `#F6F6F7`
- **Yüzey (`surfaceCard`):** `#FFFFFF` (çok hafif gölge)
- **İkincil yüzey (`surfaceElevated`):** `#EFEFF2`
- **İnce çizgi (`borderSubtle`):** `#E6E6EA`
- **Metin:** Birincil `#111113` · İkincil `#63636A` · Üçüncül `#8E8E96`
- **Birincil buton:** Düz `#111113` zemin + `#FFFFFF` kalın yazı

### Ölçülü Durum Renkleri (Geniş kart/buton dolgusu olarak kullanılmaz)
- **Başarı / Aktif / Onay (`accent` / `statusSuccess`):** `#2FB36D` (açık temada `#1F9D5B`)
- **Uyarı (`statusWarn`):** `#E09F3E` (açık temada `#C88524`)
- **Hata / Silme (`statusError`):** `#E5484D` (açık temada `#D9383D`)

## 2. Geometri, Tipografi ve Erişilebilirlik
- **Köşe yarıçapları:** Kartlar `14dp`, kontroller/inputlar `12dp`, alt sayfalar `20dp`.
- **Kutu-içinde-kutu yasağı:** Her metin ayrı çerçeveli kutuya alınmaz; `1px` ayırıcılar ve ferah boşluklar tercih edilir.
- **Sayılar:** Tüm puan, sayaç ve gün değerlerinde `FontFeature.tabularFigures()` kullanılır.
- **Dokunma alanı:** Tüm etkileşimli hedefler en az `48x48dp` ve `SafeArea` korumalıdır.

## 3. Hareket Sistemi (`lib/core/widgets/motion_widgets.dart`)
- Sistemin `MediaQuery.disableAnimations` ayarına saygı duyulur.
- `PressableScale`: Dokunmada yumuşak `0.97` yaylı küçülme + hafif `HapticFeedback.lightImpact()`.
- `StaggeredEntrance`: Liste öğeleri `12dp` alttan `35ms` aralıkla (en fazla 6 öğe) süzülür.
- `AnimatedCounterText`: Puan ve sayaç değişimleri akıcı sayı geçişiyle güncellenir.
- `AnimatedCheckMark`, `SmoothProgressRing`, `SmoothProgressBar`: Yalnızca tik/halka/çubuk dolar; tüm satır parlatılmaz.
