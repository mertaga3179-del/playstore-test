import '../models/models.dart';

/// Her anahtar: [TR, EN]. `{x}` yer tutucuları `args` ile doldurulur.
const Map<String, List<String>> _strings = {
  // Genel
  'common.day': ['Gün {n}', 'Day {n}'],
  'common.dayShort': ['G', 'D'],
  'common.days': ['gün', 'days'],
  'common.pts': ['puan', 'pts'],
  'common.copy': ['Kopyala', 'Copy'],
  'common.copied': ['Panoya kopyalandı', 'Copied to clipboard'],
  'common.cancel': ['Vazgeç', 'Cancel'],

  // Gezinme
  'nav.discover': ['Keşfet', 'Discover'],
  'nav.active': ['Testlerim', 'My Tests'],
  'nav.developer': ['Geliştirici', 'Developer'],
  'nav.report': ['Rapor', 'Report'],

  // Üst şerit
  'wallet.available': ['Kullanılabilir Puan', 'Available Points'],
  'wallet.locked': ['Kilitli Puan', 'Locked Points'],
  'wallet.trust': ['Güven Skoru', 'Trust Score'],

  // Doğrulama modları / durumlar
  'mode.screenshotOcr': ['Ekran görüntüsü (OCR)', 'Screenshot (OCR)'],
  'mode.sdkCode': ['SDK kodu', 'SDK code'],
  'status.active': ['Aktif', 'Active'],
  'status.completed': ['Tamamlandı', 'Completed'],
  'status.eliminated': ['Elendi', 'Eliminated'],
  'status.left': ['Ayrıldı', 'Left'],
  'tester.active': ['Aktif', 'Active'],
  'tester.delayed': ['Gecikmede', 'Delayed'],
  'tester.eliminated': ['Elendi', 'Eliminated'],
  'crash.none': ['Sorun yok', 'No issue'],
  'crash.crash': ['Çökme', 'Crash'],
  'crash.freeze': ['Donma', 'Freeze'],

  // Kategoriler
  'cat.finance': ['Finans', 'Finance'],
  'cat.health': ['Sağlık', 'Health'],
  'cat.games': ['Oyun', 'Games'],
  'cat.travel': ['Seyahat', 'Travel'],
  'cat.tools': ['Araçlar', 'Tools'],
  'cat.productivity': ['Üretkenlik', 'Productivity'],

  // Keşfet
  'discover.search': ['Uygulama, geliştirici veya kategori ara', 'Search app, developer or category'],
  'discover.all': ['Tümü', 'All'],
  'discover.openSlots': ['Boş slot var', 'Open slots'],
  'discover.count': ['{n} test ilanı', '{n} test listings'],
  'discover.empty': ['Filtreye uyan ilan yok.', 'No listing matches the filter.'],
  'discover.points': ['{n} puan', '{n} pts'],
  'discover.slots': ['{a}/{b} slot', '{a}/{b} slots'],
  'discover.joined': ['Katıldın', 'Joined'],

  // İlan detay
  'detail.summary': ['Özet', 'Summary'],
  'detail.reward': ['Toplam ödül', 'Total reward'],
  'detail.verification': ['Doğrulama tipi', 'Verification type'],
  'detail.slots': ['Yedekli slot', 'Reserve slots'],
  'detail.size': ['Boyut', 'Size'],
  'detail.links': ['Test bağlantıları', 'Test links'],
  'detail.groupLink': ['Google Grup bağlantısı', 'Google Group link'],
  'detail.playLink': ['Play Store test bağlantısı', 'Play Store test link'],
  'detail.schedule': ['Kontrol günleri ve puan dilimleri', 'Check days and point shares'],
  'detail.rules': ['Kurallar', 'Rules'],
  'detail.rule.window': [
    'Her kontrol için 24 saatlik pencere vardır. Test boyunca 1 kez 12 saatlik telafi hakkın bulunur.',
    'Each check has a 24-hour window. You get one 12-hour make-up extension per test.'
  ],
  'detail.rule.qa': [
    'Gün 7 ve Gün 14 kontrollerinde çökme/donma seçimi ve en az 20 karakterlik gerçek geri bildirim zorunludur.',
    'Day 7 and Day 14 checks require a crash/freeze selection and real feedback of at least 20 characters.'
  ],
  'detail.rule.purpose': [
    'Amaç, geliştiriciye 14 günlük kapalı beta testinde gerçek QA geri bildirimi sağlamaktır.',
    'The goal is to give the developer real QA feedback during the 14-day closed beta.'
  ],
  'detail.earlyLeaveTitle': ['Erken ayrılma uyarısı', 'Early leave warning'],
  'detail.earlyLeaveText': [
    'Testten erken ayrılırsan kalan kilitli puanların yanar, güven skorun 12 puan düşer, slotun yedek havuza açılır ve geliştiricinin test süreci olumsuz etkilenir.',
    'If you leave early, your remaining locked points are burned, your trust score drops by 12, your slot reopens to the reserve pool and the developer\'s test process is affected.'
  ],
  'detail.commit': [
    'Kontrol günlerine ve kurallara uyacağımı onaylıyorum.',
    'I confirm that I will follow the check days and rules.'
  ],
  'detail.join': ['Teste Katıl', 'Join Test'],
  'detail.full': ['Slotlar dolu', 'Slots full'],
  'detail.alreadyJoined': ['Bu teste zaten katıldın. İlerleme "Testlerim" sekmesinde.', 'You already joined this test. Track progress in the "My Tests" tab.'],
  'detail.joinedMsg': ['Teste katıldın. Önce ilk kurulum doğrulamasını tamamla.', 'You joined the test. Complete the initial install verification first.'],

  // Doğrulama
  'verify.title': ['İlk Kurulum Doğrulama', 'Initial Install Verification'],
  'verify.simulated': ['Simüle', 'Simulated'],
  'verify.code': ['Oturum kodu', 'Session code'],
  'verify.hintOcr': [
    'Test uygulamasında bu kodu gösteren ekranın görüntüsünü alıp yükleyeceksin. Bu aşamada doğrulama yerel olarak simüle edilir.',
    'You will upload a screenshot of the test app showing this code. In this phase verification is simulated locally.'
  ],
  'verify.hintSdk': [
    'Test uygulamasındaki SDK bu kodu üretip doğrulayacak. Bu aşamada doğrulama yerel olarak simüle edilir.',
    'The SDK in the test app will generate and verify this code. In this phase verification is simulated locally.'
  ],
  'verify.newCode': ['Yeni kod üret', 'Generate new code'],
  'verify.split': ['Puan dağılımı (Gün 1 = %10)', 'Point split (Day 1 = 10%)'],
  'verify.complete': ['Doğrulamayı Tamamla', 'Complete Verification'],
  'verify.done': [
    'Doğrulandı. {a} puan kullanılabilir bakiyeye, {b} puan kilitli bakiyeye eklendi.',
    'Verified. {a} points added to available balance, {b} points to locked balance.'
  ],
  'verify.back': ['Testlerime dön', 'Back to my tests'],
  'verify.screenGuide': ['Beklenen ekran', 'Expected screen'],
  'verify.prompt.day1': ['Gün 1: Uygulama ana ekranı (ilk kurulum kanıtı).', 'Day 1: App home screen (initial install proof).'],
  'verify.prompt.day4': ['Gün 4: Ana ekrandan farklı bir sekme veya menü ekranı.', 'Day 4: A different tab or menu screen from the home screen.'],
  'verify.prompt.day7': ['Gün 7: Temel bir özelliğin kullanım ekranı + kısa QA notu.', 'Day 7: Core feature usage screen + short QA note.'],
  'verify.prompt.day11': ['Gün 11: Uygulamada aktif kullanım kanıtı ekranı.', 'Day 11: Active usage proof screen inside the app.'],
  'verify.prompt.day14': ['Gün 14: Final ekranı + 14. gün QA değerlendirmesi.', 'Day 14: Final screen + Day 14 QA review.'],
  'verify.scenarios': ['Görsel doğrulama testi (simüle)', 'Screenshot verification test (simulated)'],
  'verify.pickAndVerify': ['Ekran Görüntüsü Seç ve Doğrula', 'Pick & Verify Screenshot'],
  'verify.demoSimulation': ['Demo Simülasyon (Debug)', 'Demo Simulation (Debug)'],
  'verify.pickError': ['Görsel okunamadı. Geçerli bir PNG veya JPEG ekran görüntüsü seç.', 'Could not read image. Please pick a valid PNG or JPEG screenshot.'],
  'verify.scenario.clean': ['Temiz görsel', 'Clean image'],
  'verify.scenario.duplicate': ['Aynı görsel', 'Same image'],
  'verify.scenario.staleTimestamp': ['Eski tarih', 'Old timestamp'],
  'verify.scenario.lowTextGame': ['Düşük metinli oyun', 'Low-text game'],
  'verify.decision.passed': ['Geçti', 'Passed'],
  'verify.decision.passedDesc': ['Zaman damgası, dHash ve OCR doğrulaması uygun.', 'Timestamp, dHash and OCR checks passed.'],
  'verify.decision.suspicious': ['Şüpheli', 'Suspicious'],
  'verify.decision.suspiciousDesc': ['48 saatlik geliştirici inceleme/itiraz akışına düşer; itiraz gelmezse otomatik onaylanır.', 'Enters the 48-hour developer review/objection queue; auto-approved if uncontested.'],
  'verify.decision.rejected': ['Reddedildi', 'Rejected'],
  'verify.decision.rejectedDesc': ['Yeni ve taze bir ekran görüntüsü ile tekrar dene.', 'Retry with a fresh, distinct screenshot.'],
  'verify.reason.ok': ['Tüm sinyaller doğrulandı.', 'All verification signals passed.'],
  'verify.reason.timestampStale': ['Ekran görüntüsü 5 dakikadan eski.', 'Screenshot is older than 5 minutes.'],
  'verify.reason.timestampFuture': ['Zaman damgası UTC saatinden ileri; cihaz saati uyumsuz.', 'Timestamp is ahead of UTC clock; clock mismatch.'],
  'verify.reason.timestampMissing': ['Zaman damgası metadata bilgisi eksik; geliştirici incelemesine düşer.', 'Timestamp metadata is missing; routed to developer review.'],
  'verify.reason.duplicateImage': ['Önceki kontrollerle aynı veya kırpılmış görsel (Hamming <= 5).', 'Same or cropped image from an earlier check (Hamming <= 5).'],
  'verify.reason.nearDuplicateImage': ['Önceki görsele çok yakın (Hamming 6-10); geliştirici incelemesine düşer.', 'Very similar to an earlier image (Hamming 6-10); routed to developer review.'],
  'verify.reason.lowVarianceScreen': ['Düşük varyanslı tek renk veya çok karanlık ekran; geliştirici incelemesine düşer.', 'Low-variance blank or very dark screen; routed to developer review.'],
  'verify.reason.ocrLowText': ['Düşük metin yoğunluğu (oyun/sade arayüz); geliştirici onayına düşer.', 'Low text density (game/minimal UI); routed to developer approval.'],
  'verify.reason.ocrMismatch': ['Uygulama adı veya beklenen ekran metni bulunamadı; geliştirici onayına düşer.', 'App name or expected screen text not found; routed to developer approval.'],
  'verify.dhashLabel': ['dHash (64-bit)', 'dHash (64-bit)'],
  'verify.hammingLabel': ['Min. Hamming', 'Min. Hamming'],
  'verify.ocrCharsLabel': ['OCR karakter', 'OCR chars'],
  'verify.sdkV2Title': ['SDK Doğrulama (V2 Hazır)', 'SDK Verification (V2 Ready)'],
  'verify.sdkV2Info': ['Bu ilan V2 SDK kodu modunu kullanır. Ekran görüntüsü gerekmez; gerçek SDK entegrasyonu V2 sürümünde otomatik oturum doğrulaması sağlayacaktır.', 'This listing uses V2 SDK code mode. No screenshot is needed; the native SDK integration will verify sessions automatically in V2.'],

  // Aktif testler
  'active.empty': ['Henüz aktif testin yok. Keşfet sekmesinden bir teste katıl.', 'You have no active tests yet. Join one from the Discover tab.'],
  'active.goDiscover': ['Test havuzuna git', 'Go to test pool'],
  'active.riskTitle': ['Kendi ilanın duraklatılma riski', 'Your own listing may be paused'],
  'active.riskText': [
    'Bir kontrolün gecikmede. Telafi hakkını kullanmazsan elenirsin ve kendi ilanın duraklatılabilir.',
    'A check is overdue. If you miss the make-up window you are eliminated and your own listing may be paused.'
  ],
  'active.next': ['Sonraki kontrol', 'Next check'],
  'active.simDay': ['Test günü (simülasyon)', 'Test day (simulated)'],
  'active.earned': ['Kazanılan', 'Earned'],
  'active.verifyNow': ['Şimdi Doğrula', 'Verify Now'],
  'active.leave': ['Ayrıl', 'Leave'],
  'active.leaveTitle': ['Testten ayrıl?', 'Leave the test?'],
  'active.leaveConfirm': ['Ayrıl', 'Leave'],
  'active.openReport': ['Raporu Aç', 'Open Report'],
  'active.advance': ['Sonraki Güne İlerle (+24 sa)', 'Advance to Next Day (+24 h)'],
  'active.advance6': ['+6 sa', '+6 h'],
  'clock.label': ['Simüle UTC saati', 'Simulated UTC time'],
  'unit.d': ['g', 'd'],
  'unit.h': ['sa', 'h'],
  'unit.m': ['dk', 'm'],
  'active.pendingReview': ['Onay bekleyen (48 sa)', 'Pending review (48 h)'],
  'active.pausedTitle': ['İlanın duraklatıldı', 'Your listing is paused'],
  'active.pausedText': ['3 günden fazla geciken görevin var; kendi ilanına yeni testçi alımı durdu.', 'You have a task overdue by more than 3 days; new testers cannot join your listing.'],
  'dev.pausedTitle': ['Testçi alımı durdu', 'Tester intake paused'],
  'dev.pausedText': ['3 günden fazla geciken bir görevin var. Görevi çözene kadar ilanına yeni testçi alınmaz.', 'You have a task overdue by more than 3 days. No new testers join your listing until it is resolved.'],
  'dev.errTrust': ['Güven skorun %75 altında: aynı anda yalnızca 1 ilan açabilirsin.', 'Trust below 75%: you can only have 1 listing at a time.'],
  'detail.trustTitle': ['Güven skoru yetersiz', 'Trust score too low'],
  'detail.trustBlock': ['Yüksek ödüllü ve V2 ücretli ilanlara katılmak için güven skoru en az %80 olmalı.', 'You need a trust score of at least 80% to join high-reward and V2 paid listings.'],
  'notice.autoApproved': ['{app}: Gün {d} gönderimine 48 saat içinde itiraz gelmedi, otomatik onaylandı. {p} puan kilitten çıktı.', '{app}: no objection to the Day {d} submission within 48 h; auto-approved. {p} points released.'],
  'notice.approved': ['{app}: Gün {d} gönderimi geliştirici tarafından onaylandı. {p} puan kilitten çıktı.', '{app}: Day {d} submission approved by developer. {p} points released.'],
  'notice.objected': ['{app}: Gün {d} gönderimine itiraz edildi, {p} puan yandı.', '{app}: the Day {d} submission was objected; {p} points burned.'],
  'notice.forfeit.missedWindow': ['{app}: kontrol penceresi ve telafi hakkı kaçırıldı. {p} kilitli puan yandı, güven skoru -12, slot yedek havuza açıldı.', '{app}: check window and make-up missed. {p} locked points burned, trust -12, slot reopened to the reserve pool.'],
  'notice.forfeit.installTimeout': ['{app}: 12 saat içinde ilk doğrulama yapılmadı. Slot düştü, güven skoru -12.', '{app}: no initial verification within 12 h. Slot dropped, trust -12.'],
  'notice.forfeit.leftEarly': ['{app}: erken ayrıldın. {p} kilitli puan yandı, güven skoru -12, slot yedek havuza açıldı.', '{app}: you left early. {p} locked points burned, trust -12, slot reopened to the reserve pool.'],
  'active.countUpcoming': ['Gün {d} kontrolüne {t}', 'Day {d} check in {t}'],
  'active.countOpen': ['Gün {d} penceresi açık · {t} kaldı', 'Day {d} window open · {t} left'],
  'active.countInstall': ['İlk doğrulama için {t} kaldı', '{t} left for initial verification'],
  'active.countDelayed': ['Gün {d} gecikmede · telafi {t} kaldı', 'Day {d} overdue · make-up {t} left'],

  // Ara kontrol
  'checkin.title': ['Gün {d} Kontrolü', 'Day {d} Check'],
  'checkin.share': ['Puan dilimi', 'Point share'],
  'checkin.points': ['Bu kontrolden', 'From this check'],
  'checkin.extension': ['Telafi hakkı', 'Make-up extension'],
  'checkin.extensionUse': ['Gönderince kullanılır', 'Used on submit'],
  'checkin.qa': ['Kısa QA', 'Quick QA'],
  'checkin.usedApp': ['Test uygulamasını bu dönemde kullandım.', 'I used the test app during this period.'],
  'checkin.crashQ': ['Çökme veya donma yaşadın mı? (zorunlu)', 'Did you experience a crash or freeze? (required)'],
  'checkin.crashQOpt': ['Çökme veya donma yaşadın mı? (isteğe bağlı)', 'Did you experience a crash or freeze? (optional)'],
  'checkin.feedback': ['Geri bildirim (en az 20 karakter)', 'Feedback (at least 20 characters)'],
  'checkin.feedbackOpt': ['Not (isteğe bağlı)', 'Note (optional)'],
  'checkin.submit': ['Kontrolü Gönder', 'Submit Check'],
  'checkin.errUsed': ['Devam etmek için uygulamayı kullandığını onayla.', 'Confirm that you used the app to continue.'],
  'checkin.errCrash': ['Çökme/donma durumunu seçmelisin.', 'You must select the crash/freeze status.'],
  'checkin.errFeedback': ['Geri bildirim en az {n} karakter olmalı.', 'Feedback must be at least {n} characters.'],
  'checkin.notOpen': ['Bu kontrol şu an açık değil.', 'This check is not open right now.'],
  'checkin.alreadyDone': ['Bu kontrol tamamlandı.', 'This check is completed.'],
  'checkin.saved': ['Kontrol kaydedildi, puan 48 saatlik inceleme sonrası çözülecek.', 'Check saved, points will release after 48 h review.'],
  'checkin.savedSuspicious': ['Şüpheli olarak kaydedildi; 48 saatlik geliştirici inceleme/itiraz akışına düştü.', 'Saved as suspicious; routed to 48-hour developer review/objection queue.'],

  // Geliştirici
  'dev.myListings': ['İlanlarım', 'My listings'],
  'dev.noListing': ['Henüz ilanın yok. Aşağıdan ekle.', 'You have no listings yet. Add one below.'],
  'dev.summary': ['Test kullanıcıları özeti', 'Tester summary'],
  'dev.testers': ['Test kullanıcıları', 'Testers'],
  'dev.anon': ['Kimlikler anonimdir; yalnızca durum görünür.', 'Identities are anonymous; only status is visible.'],
  'dev.noTesters': ['Bu ilana henüz test kullanıcısı katılmadı.', 'No testers have joined this listing yet.'],
  'dev.suspicious': ['Şüpheli gönderim', 'Suspicious submission'],
  'flag.fast': ['Kontrol alışılmadık hızlı tamamlandı.', 'Check completed unusually fast.'],
  'flag.dup': ['Geri bildirim metni başka bir gönderimle aynı.', 'Feedback text duplicates another submission.'],
  'dev.approve': ['Onayla', 'Approve'],
  'dev.object': ['İtiraz Et', 'Object'],
  'dev.approvedMsg': ['{id} gönderimi onaylandı; kilitli dilim serbest bırakıldı.', '{id} submission approved; locked slice released.'],
  'dev.objectedMsg': ['{id} gönderimine itiraz edildi; ilgili dilim yakıldı.', '{id} submission objected; slice burned.'],
  'dev.addTitle': ['Yeni ilan ekle', 'Add new listing'],
  'dev.fName': ['Uygulama adı', 'App name'],
  'dev.fDesc': ['Kısa açıklama', 'Short description'],
  'dev.fReward': ['Toplam ödül (puan)', 'Total reward (pts)'],
  'dev.fSize': ['Boyut (MB)', 'Size (MB)'],
  'dev.fSlots': ['Yedekli slot hedefi (16-18)', 'Reserve slot target (16-18)'],
  'dev.add': ['İlanı Ekle', 'Add Listing'],
  'dev.added': ['İlan eklendi.', 'Listing added.'],
  'dev.me': ['Ben', 'Me'],
  'dev.errName': ['Uygulama adı en az 2 karakter olmalı.', 'App name must be at least 2 characters.'],
  'dev.errLinks': ['Bağlantılar https:// ile başlamalı.', 'Links must start with https://.'],
  'dev.errReward': ['Ödül 20 ile 300 puan arasında olmalı.', 'Reward must be between 20 and 300 points.'],
  'dev.errSize': ['Geçerli bir boyut gir.', 'Enter a valid size.'],

  // Rapor + ayarlar
  'report.title': ['14. Gün Final ve QA Raporu', 'Day 14 Final and QA Report'],
  'report.empty': [
    'Henüz tamamlanmış test yok. Bir testi 14. güne kadar tamamladığında rapor burada görünür.',
    'No completed test yet. The report appears here once you finish a test through Day 14.'
  ],
  'report.consoleSummary': ['Play Console Kapalı Test Özeti', 'Play Console Closed Test Summary'],
  'report.copy': ['Panoya Kopyala', 'Copy to Clipboard'],
  'report.heading': ['Play Console Kapalı Test Özeti', 'Play Console Closed Test Summary'],
  'report.app': ['Uygulama', 'App'],
  'report.duration': ['Test süresi', 'Test duration'],
  'report.checks': ['Tamamlanan kontroller', 'Completed checks'],
  'report.verification': ['Doğrulama yöntemi', 'Verification method'],
  'report.crashes': ['Çökme bildirimi', 'Crash reports'],
  'report.freezes': ['Donma bildirimi', 'Freeze reports'],
  'report.feedback': ['Geri bildirimler', 'Feedback'],
  'report.noFeedback': ['Metin geri bildirimi yok', 'No written feedback'],
  'settings.title': ['Ayarlar', 'Settings'],
  'settings.language': ['Dil', 'Language'],
  'settings.dark': ['Koyu tema', 'Dark theme'],
  'settings.reminders': ['Kontrol Günü Hatırlatmaları', 'Check Day Reminders'],
  'settings.remindersHint': [
    'Gün 4, 7, 11 ve 14 pencere açılışı ile kapanıştan 6 saat önce esnek bildirim.',
    'Inexact reminders at Day 4, 7, 11, and 14 opening and 6 hours before close.'
  ],
  'settings.support': ['Destek', 'Support'],
  'settings.purpose': [
    'Bu uygulama, Google Play kapalı testlerinde gerçek beta test ve QA geri bildirimi toplamak içindir.',
    'This app is for collecting real beta testing and QA feedback during Google Play closed tests.'
  ],

  // Tanıtım (Onboarding)
  'onboard.subtitle': ['Kapalı Beta QA', 'Closed Beta QA'],
  'onboard.skip': ['Atla', 'Skip'],
  'onboard.back': ['Geri', 'Back'],
  'onboard.next': ['İleri', 'Next'],
  'onboard.start': ['Başla', 'Get Started'],
  'onboard.s1Title': ['14 Günlük Kapalı Beta QA', '14-Day Closed Beta QA'],
  'onboard.s1Body': [
    'Google Play kapalı test sürecindeki geliştiricilere gerçek kullanım ve QA geri bildirimi sağla.',
    'Provide real usage and QA feedback for developers running 14-day Google Play closed tests.'
  ],
  'onboard.s2Title': ['Kademeli Kilitli Puan ve Güven', 'Staged Locked Points & Trust'],
  'onboard.s2Body': [
    'Ödül Gün 1, 4, 7, 11 ve 14 kontrollerinde kademeli çözülür. Her kontrol 24 saat açıktır ve test boyunca 1 kez 12 saatlik telafi hakkı bulunur.',
    'Rewards unlock across Day 1, 4, 7, 11, and 14 checks. Each window is open for 24 hours with one 12-hour make-up extension per test.'
  ],
  'onboard.s3Title': ['Cihaz İçi Doğrulama ve Gizlilik', 'On-Device Verification & Privacy'],
  'onboard.s3Body': [
    'Ham ekran görüntüleri kalıcı saklanmaz; yalnızca 64-bit dHash ve doğrulama özeti tutulur. Geniş cihaz izinleri istenmez.',
    'Raw screenshots are never stored permanently; only a 64-bit dHash and verification summary are kept. No intrusive permissions.'
  ],

  // Giriş / Kayıt
  'auth.heading': ['Geliştirici QA Hesabı', 'Developer QA Account'],
  'auth.subheading': [
    'Kapalı beta testlerine katılmak veya kendi ilanını yönetmek için oturum aç.',
    'Sign in to join closed beta tests or manage your own listing.'
  ],
  'auth.signIn': ['Giriş Yap', 'Sign In'],
  'auth.register': ['Kayıt Ol', 'Create Account'],
  'auth.name': ['Görünen ad (isteğe bağlı)', 'Display name (optional)'],
  'auth.email': ['E-posta', 'Email'],
  'auth.password': ['Şifre', 'Password'],
  'auth.passwordHint': ['En az 6 karakter', 'At least 6 characters'],
  'auth.google': ['Google ile Devam Et', 'Continue with Google'],
  'auth.googleMockNote': [
    'Şimdilik yerel MockAuthRepository üzerinde çalışır; Supabase Auth Aşama 2\'de bağlanacaktır.',
    'Currently runs locally on MockAuthRepository; Supabase Auth connects in Phase 2.'
  ],
  'auth.errEmail': ['Geçerli bir e-posta adresi gir.', 'Enter a valid email address.'],
  'auth.errPassword': ['Şifre en az 6 karakter olmalı.', 'Password must be at least 6 characters.'],
  'auth.errExists': ['Bu e-posta zaten kayıtlı. Giriş yapmayı dene.', 'This email is already registered. Try signing in.'],
  'auth.errWrongPass': ['Şifre hatalı.', 'Incorrect password.'],
  'auth.errGeneric': ['Oturum açılamadı.', 'Could not sign in.'],
  'auth.errNetwork': ['Sunucuya bağlanılamadı. İnternet bağlantını kontrol et.', 'Could not connect to server. Check your internet connection.'],
  'auth.errGoogleNotConfigured': ['Google ile giriş Supabase OAuth kurulumu tamamlandıktan sonra etkinleştirilecektir.', 'Google sign-in will be enabled once Supabase OAuth is configured.'],
  'error.authRequired': ['Bu işlem için oturum açmalısın.', 'You need to sign in for this action.'],
  'error.network': ['Ağ hatası oluştu. Daha sonra tekrar dene.', 'A network error occurred. Please try again later.'],
  'error.rpc': ['Sunucu işlemi tamamlanamadı.', 'Server request could not be completed.'],

  // Durum görünümleri
  'state.loading': ['Yükleniyor…', 'Loading…'],
  'state.retry': ['Tekrar Dene', 'Retry'],

  // Topluluk güvenliği / Şikâyet
  'moderation.action': ['Bildir', 'Report'],
  'moderation.title': ['İçeriği Bildir', 'Report Content'],
  'moderation.feedbackTarget': ['Testçi gönderimi', 'Tester submission'],
  'moderation.reason.spam': ['Spam veya aldatıcı ilan', 'Spam or misleading listing'],
  'moderation.reason.inappropriateFeedback': ['Uygunsuz geri bildirim', 'Inappropriate feedback'],
  'moderation.reason.harmfulOrFake': ['Zararlı veya sahte içerik', 'Harmful or fake content'],
  'moderation.reason.other': ['Diğer', 'Other'],
  'moderation.details': ['Kısa açıklama (isteğe bağlı)', 'Short details (optional)'],
  'moderation.submit': ['Raporu Gönder', 'Submit Report'],
  'moderation.submitted': ['Bildirimin alındı, inceleme sırasına eklendi.', 'Your report was received and queued for review.'],
  'moderation.duplicate': ['Bu içeriği daha önce bildirdin.', 'You have already reported this content.'],
  'moderation.failed': ['Bildirim gönderilemedi. Daha sonra tekrar dene.', 'Could not submit report. Please try again later.'],

  // Yasal & Hesap Silme
  'legal.privacy': ['Gizlilik Politikası', 'Privacy Policy'],
  'legal.terms': ['Kullanım Koşulları', 'Terms of Use'],
  'account.title': ['Hesap', 'Account'],
  'account.provider': ['Sağlayıcı', 'Provider'],
  'account.signOut': ['Çıkış Yap', 'Sign Out'],
  'delete.button': ['Hesabı Sil', 'Delete Account'],
  'delete.title': ['Hesabını kalıcı olarak sil?', 'Permanently delete your account?'],
  'delete.warning': [
    'Bu işlem geri alınamaz. Aktif test slotların, kilitli ve kullanılabilir puanların, yerel oturum özetin ve planlı bildirimlerin sıfırlanır.',
    'This cannot be undone. Your active test slots, locked and available points, local session summary, and scheduled reminders will be cleared.'
  ],
  'delete.prompt': ['Onaylamak için "{word}" yaz:', 'Type "{word}" to confirm:'],
  'delete.keyword': ['SİL', 'DELETE'],
  'delete.confirm': ['Hesabı Kalıcı Sil', 'Delete Permanently'],
};

String translate(AppLang lang, String key, [Map<String, String>? args]) {
  final entry = _strings[key];
  if (entry == null) return key;
  var s = entry[lang == AppLang.tr ? 0 : 1];
  args?.forEach((k, v) => s = s.replaceAll('{$k}', v));
  return s;
}
