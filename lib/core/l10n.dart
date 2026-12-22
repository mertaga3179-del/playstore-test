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
  'nav.groups': ['Gruplar', 'Groups'],
  'nav.myApps': ['Uygulamalarım', 'My Apps'],
  'nav.profile': ['Profil', 'Profile'],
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
  'cat.education': ['Eğitim', 'Education'],
  'cat.other': ['Diğer', 'Other'],

  // Keşfet
  'discover.subtitle': ['Puan kazanmak için uygulamaları test et ve geri bildirim ver.', 'Test apps and share feedback to earn points.'],
  'discover.search': ['Uygulama veya geliştirici ara...', 'Search app or developer...'],
  'discover.addCtaTitle': ['Uygulamanı listeye ekle', 'List your app'],
  'discover.addCtaSub': ['Gerçek geliştiriciler tarafından test edilsin', 'Get tested by real developers'],
  'discover.all': ['Tümü', 'All'],
  'discover.openSlots': ['Boş Yer Var', 'Open Spots'],
  'discover.activeFilter': ['Aktif Testlerim', 'Active Tests'],
  'discover.clearFilter': ['Filtreyi Temizle', 'Clear Filters'],
  'discover.activeHeader': ['Aktif Testlerim', 'Active Tests'],
  'discover.activeEmpty': ['Henüz katıldığın aktif bir test yok.', 'You have not joined any active test yet.'],
  'discover.exploreBtn': ['Uygulamaları Keşfet', 'Explore Apps'],
  'discover.count': ['{n} uygulama', '{n} apps'],
  'discover.empty': ['Aramana veya filtreye uyan uygulama yok.', 'No apps match your search or filter.'],
  'discover.points': ['+{n} Puan', '+{n} Pts'],
  'discover.spotsLeft': ['{n} yer kaldı', '{n} spots left'],
  'discover.spotsOf': ['{b} kontenjandan {a} yer kaldı', '{a} of {b} spots left'],
  'discover.spotFull': ['Dolu', 'Full'],
  'discover.slots': ['{a}/{b} slot', '{a}/{b} slots'],
  'discover.joined': ['Katıldın', 'Joined'],
  'discover.dayProgress': ['Gün {a} / {b}', 'Day {a} / {b}'],
  'discover.stateOpen': ['Kontrol Açık', 'Check Open'],
  'discover.stateDelayed': ['Gecikmede', 'Overdue'],
  'discover.stateVerified': ['Doğrulandı', 'Verified'],
  'discover.stateCompleted': ['Tamamlandı', 'Completed'],

  // İlan detay
  'detail.summary': ['Özet', 'Summary'],
  'detail.about': ['Test Notu', 'Test Focus'],
  'detail.reward': ['Toplam ödül', 'Total reward'],
  'detail.verification': ['Doğrulama tipi', 'Verification type'],
  'detail.slots': ['Kontenjan', 'Availability'],
  'detail.size': ['Boyut', 'Size'],
  'detail.links': ['Test bağlantıları', 'Test links'],
  'detail.groupLink': ['Google Grup bağlantısı', 'Google Group link'],
  'detail.playLink': ['Play Store test bağlantısı', 'Play Store test link'],
  'detail.schedule': ['14 Günlük QA Özeti', '14-Day QA Summary'],
  'detail.qaRow1': ['Test süresi', 'Test duration'],
  'detail.qaRow1Val': ['14 gün · 5 kontrol', '14 days · 5 checks'],
  'detail.qaRow2': ['Kontrol günleri', 'Check days'],
  'detail.qaRow2Val': ['Gün 1, 4, 7, 11, 14', 'Day 1, 4, 7, 11, 14'],
  'detail.qaRow3': ['QA geri bildirimi', 'QA feedback'],
  'detail.qaRow3Val': ['Gün 7 & Gün 14 kısa not', 'Short note on Day 7 & 14'],
  'detail.rules': ['Kurallar', 'Rules'],
  'detail.rule.window': [
    'Her kontrol için 24 saatlik pencere vardır. Test boyunca 1 kez 12 saatlik telafi hakkın bulunur.',
    'Each check has a 24-hour window. You get one 12-hour make-up extension per test.'
  ],
  'detail.rule.qa': [
    'Gün 7 ve Gün 14 kontrollerinde çökme/donma bildirimi ve en az 20 karakterlik gerçek geri bildirim zorunludur.',
    'Day 7 and Day 14 checks require crash/freeze reporting and real feedback of at least 20 characters.'
  ],
  'detail.rule.purpose': [
    'Amaç, geliştiriciye 14 günlük kapalı beta testinde gerçek QA geri bildirimi sağlamaktır.',
    'The goal is to give the developer real QA feedback during the 14-day closed beta.'
  ],
  'detail.earlyLeaveTitle': ['Erken ayrılma uyarısı', 'Early leave warning'],
  'detail.earlyLeaveText': [
    'Testten erken ayrılırsan kalan kilitli puanların yanar, güven skorun 12 puan düşer, yerin havuza geri açılır.',
    'If you leave early, your remaining locked points are forfeited, your trust score drops by 12, and your spot reopens.'
  ],
  'detail.commit': [
    '14 günlük kontrol günlerine ve kurallara uyacağımı onaylıyorum.',
    'I confirm that I will follow the 14-day check schedule and rules.'
  ],
  'detail.join': ['Teste Katıl', 'Join Test'],
  'detail.goCheck': ['Kontrole Git', 'Go to Check'],
  'detail.full': ['Kontenjan Dolu', 'No Spots Left'],
  'detail.alreadyJoined': ['Bu teste zaten katıldın. Kontrole geçebilirsin.', 'You already joined this test. You can jump straight to your check.'],
  'detail.joinedMsg': ['Teste katıldın. İlk kurulum doğrulamasını tamamla.', 'You joined the test. Complete initial install verification.'],

  // Doğrulama
  'verify.title': ['İlk Kurulum Doğrulama', 'Initial Setup Verification'],
  'verify.code': ['Oturum kodu', 'Session code'],
  'verify.hintOcr': [
    'Test uygulamasını açtıktan sonra bu adımı ekran görüntüsü ile tamamlayın.',
    'Open the test app and complete this step with a fresh screenshot.'
  ],
  'verify.hintSdk': [
    'Test uygulamasındaki doğrulama kodu hazır olduğunda işlemi tamamlayın.',
    'Complete verification once your test app session is ready.'
  ],
  'verify.newCode': ['Yeni kod üret', 'Generate new code'],
  'verify.split': ['Gün 1 Puan Dağılımı', 'Day 1 Point Split'],
  'verify.complete': ['Doğrulamayı Tamamla', 'Complete Verification'],
  'verify.done': [
    'Doğrulandı. +{a} puan bakiyene eklendi, +{b} puan kalan kontrollerde açılacak.',
    'Verified. +{a} points added to your balance, +{b} points unlock across remaining checks.'
  ],
  'verify.back': ['Testlere dön', 'Back to tests'],
  'verify.stepsTitle': ['Nasıl Doğrulanır?', 'How to Verify'],
  'verify.step1': ['1. Uygulamayı aç ve kısa süre dene.', '1. Open and try the app briefly.'],
  'verify.step2': ['2. Uygulama içindeyken güncel bir ekran görüntüsü al.', '2. Take a fresh screenshot while inside the app.'],
  'verify.step3': ['3. Görseli seçip gönder.', '3. Pick and submit the screenshot below.'],
  'verify.privacyNote': ['Ham ekran görüntüsü kalıcı olarak saklanmaz.', 'Raw screenshots are never stored permanently.'],
  'verify.prompt.day1': ['Gün 1: Uygulama ana ekranı', 'Day 1: App home screen'],
  'verify.prompt.day4': ['Gün 4: Ana ekrandan farklı bir sekme veya menü', 'Day 4: A different tab or menu screen'],
  'verify.prompt.day7': ['Gün 7: Temel bir özellik ekranı ve kısa QA notu', 'Day 7: Core feature screen and short QA note'],
  'verify.prompt.day11': ['Gün 11: Aktif kullanım ekranı', 'Day 11: Active usage screen'],
  'verify.prompt.day14': ['Gün 14: Final ekranı ve genel QA değerlendirmesi', 'Day 14: Final screen and overall QA review'],
  'verify.pickAndVerify': ['Ekran Görüntüsü Seç ve Doğrula', 'Pick & Verify Screenshot'],
  'verify.demoSimulation': ['Demo Simülasyon (Debug)', 'Demo Simulation (Debug)'],
  'verify.pickError': ['Görsel okunamadı. Geçerli bir PNG veya JPEG ekran görüntüsü seç.', 'Could not read image. Please pick a valid PNG or JPEG screenshot.'],
  'verify.scenario.clean': ['Temiz görsel', 'Clean image'],
  'verify.scenario.duplicate': ['Aynı görsel', 'Same image'],
  'verify.scenario.staleTimestamp': ['Eski tarih', 'Old timestamp'],
  'verify.scenario.lowTextGame': ['Düşük metinli oyun', 'Low-text game'],
  'verify.decision.passed': ['Doğrulandı', 'Verified'],
  'verify.decision.passedDesc': ['Kontrol başarıyla doğrulandı. İlgili puan dilimi bakiyene tanımlandı.', 'Check verified successfully. Your point share has been credited.'],
  'verify.decision.suspicious': ['Sistem İncelemesinde', 'Under System Review'],
  'verify.decision.suspiciousDesc': ['Sistem ek incelemesi gerekiyor. Gönderimin kaydedildi; otomatik sistem kontrolü 48 saat içinde tamamlanır.', 'Additional system check is needed. Your submission is saved and will complete automatic review within 48 hours.'],
  'verify.decision.rejected': ['Geçersiz', 'Invalid'],
  'verify.decision.rejectedDesc': ['Lütfen güncel ve yeni bir ekran görüntüsü seçip tekrar deneyin.', 'Please pick a fresh, distinct screenshot and try again.'],
  'verify.reason.ok': ['Ekran görüntüsü doğrulandı.', 'Screenshot verified.'],
  'verify.reason.timestampStale': ['Ekran görüntüsü kontrol penceresi dışındaki eski bir tarihe ait.', 'Screenshot belongs to an older timestamp outside the check window.'],
  'verify.reason.timestampFuture': ['Ekran görüntüsünün tarihi cihaz saatiyle uyumsuz görünüyor.', 'Screenshot timestamp does not match current UTC time.'],
  'verify.reason.timestampMissing': ['Görselin tarih bilgisi okunamadı; sistem incelemesine alındı.', 'Image timestamp could not be read; queued for system review.'],
  'verify.reason.duplicateImage': ['Bu ekran görüntüsü daha önce kullanılmış.', 'This screenshot has already been used.'],
  'verify.reason.nearDuplicateImage': ['Bu görsel önceki kontrolle neredeyse aynı; sistem incelemesine alındı.', 'This image is nearly identical to an earlier check; queued for system review.'],
  'verify.reason.lowVarianceScreen': ['Ekranda yeterli uygulama içeriği algılanamadı; sistem incelemesine alındı.', 'Not enough app content detected; queued for system review.'],
  'verify.reason.ocrLowText': ['Ekranda yeterli metin algılanamadı; otomatik sistem incelemesine alındı.', 'Limited text detected on screen; queued for automatic system review.'],
  'verify.reason.ocrMismatch': ['Beklenen uygulama içeriği algılanamadı; sistem incelemesine alındı.', 'Expected app content was not detected; queued for system review.'],
  'verify.sdkV2Title': ['Otomatik Oturum Doğrulama', 'Automatic Session Verification'],
  'verify.sdkV2Info': ['Bu uygulama için ekran görüntüsü gerekmez; uygulama içi oturum kontrolü otomatik yapılır.', 'No screenshot is needed for this app; session checks run automatically.'],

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
  'checkin.qa': ['Kısa QA Geri Bildirimi', 'Quick QA Feedback'],
  'checkin.usedApp': ['Test uygulamasını bu dönemde aktif kullandım.', 'I actively used the test app during this period.'],
  'checkin.issueToggle': ['Çökme veya donma yaşadım', 'I experienced a crash or freeze'],
  'checkin.issueType': ['Yaşanan sorun türü', 'Issue type'],
  'checkin.crashQ': ['Çökme veya donma yaşadın mı? (zorunlu)', 'Did you experience a crash or freeze? (required)'],
  'checkin.crashQOpt': ['Çökme veya donma yaşadın mı? (isteğe bağlı)', 'Did you experience a crash or freeze? (optional)'],
  'checkin.feedback': ['Geri bildirim (En az 20 karakter)', 'Feedback (At least 20 characters)'],
  'checkin.feedbackOpt': ['Geri bildirim notu (isteğe bağlı)', 'Feedback note (optional)'],
  'checkin.minCharsHint': ['En az {n} karakter · şu an {len}', 'At least {n} characters · now {len}'],
  'checkin.submit': ['Kontrolü Gönder', 'Submit Check'],
  'checkin.errUsed': ['Devam etmek için uygulamayı kullandığını onayla.', 'Confirm that you used the app to continue.'],
  'checkin.errCrash': ['Sorun türünü (Çökme veya Donma) seçmelisin.', 'Please select the issue type (Crash or Freeze).'],
  'checkin.errFeedback': ['Geri bildirim en az {n} karakter olmalı.', 'Feedback must be at least {n} characters.'],
  'checkin.notOpen': ['Bu kontrol şu an açık değil.', 'This check is not open right now.'],
  'checkin.alreadyDone': ['Bu kontrol tamamlandı.', 'This check is completed.'],
  'checkin.saved': ['Kontrol kaydedildi, puan 48 saatlik inceleme sonrası çözülecek.', 'Check saved, points will release after 48 h review.'],
  'checkin.savedSuspicious': ['Sistem incelemesine alındı; 48 saat içinde otomatik kontrol tamamlanacak.', 'Routed to system review; automatic check completes within 48 hours.'],
  'debug.toolsTitle': ['Geliştirici Araçları (Debug)', 'Developer Tools (Debug)'],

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
  'settings.langSystem': ['Sistem Varsayılanı', 'System Default'],
  'settings.langTr': ['Türkçe', 'Türkçe'],
  'settings.langEn': ['English', 'English'],
  'settings.dark': ['Koyu tema', 'Dark theme'],
  'settings.reminders': ['Kontrol Günü Hatırlatmaları', 'Check Day Reminders'],
  'settings.remindersHint': [
    'Gün 4, 7, 11 ve 14 pencere açılışı ile kapanıştan 6 saat önce esnek bildirim.',
    'Inexact reminders at Day 4, 7, 11, and 14 opening and 6 hours before close.'
  ],
  'settings.support': ['Destek', 'Support'],
  'settings.supportNote': [
    'Geri bildirim ve içerik bildirimi araçları uygulama içinden kullanılabilir.',
    'Feedback and content reporting tools are available directly inside the app.'
  ],
  'settings.sectionAppearance': ['Görünüm ve Dil', 'Appearance & Language'],
  'settings.sectionNotifications': ['Bildirimler', 'Notifications'],
  'settings.sectionLegal': ['Yasal ve Destek', 'Legal & Support'],
  'settings.sectionAccount': ['Hesap', 'Account'],
  'settings.purpose': [
    'Bu uygulama, Google Play kapalı testlerinde gerçek beta test ve QA geri bildirimi toplamak içindir.',
    'This app is for collecting real beta testing and QA feedback during Google Play closed tests.'
  ],

  // Profil
  'profile.available': ['Kullanılabilir', 'Available'],
  'profile.locked': ['Kilitli', 'Locked'],
  'profile.trust': ['Güven Skoru', 'Trust Score'],
  'profile.menuApps': ['Uygulamalarım', 'My Apps'],
  'profile.menuHow': ['Nasıl Çalışır', 'How It Works'],
  'profile.menuGuide': ['Play Console Kurulum Rehberi', 'Play Console Setup Guide'],
  'profile.menuReports': ['14. Gün QA Raporları', 'Day 14 QA Reports'],
  'profile.menuSettings': ['Ayarlar', 'Settings'],
  'profile.guideReady': ['Tamamlandı', 'Completed'],
  'profile.guideSteps': ['{a}/4 Adım', '{a}/4 Steps'],
  'profile.defaultName': ['Geliştirici', 'Developer'],

  // 14. Gün QA Raporları
  'qa.title': ['14. Gün QA Raporları', 'Day 14 QA Reports'],
  'qa.empty': ['Rapor oluşturmak için önce bir uygulama ekle.', 'Add an app first to generate a QA report.'],
  'qa.addApp': ['Uygulama Ekle', 'Add App'],
  'qa.statParticipants': ['Katılımcı', 'Participants'],
  'qa.statCompleted': ['Tamamlayan', 'Completed'],
  'qa.statIssues': ['Çökme / Donma', 'Crash / Freeze'],
  'qa.statFeedback': ['Geri Bildirim', 'Feedback'],
  'qa.previewTitle': ['Play Console Özet Önizleme', 'Play Console Summary Preview'],
  'qa.copyBtn': ['Raporu Panoya Kopyala', 'Copy Report to Clipboard'],

  // Nasıl Çalışır (Canlı infografik + SSS)
  'how.title': ['Nasıl Çalışır', 'How It Works'],
  'how.heroFormula': ['12 Testçi × 14 Gün = Üretim Erişimi', '12 Testers × 14 Days = Production Access'],
  'how.heroSub': [
    'Düzenli kullanım ve şeffaf sistem kurallarıyla Play Console kapalı test sürecini tamamlayın.',
    'Complete your Play Console closed beta process with regular testing and transparent system rules.'
  ],
  'how.intro': [
    'Puanlar, 14 günlük kapalı beta QA kontrollerini tamamladıkça kademeli olarak kilitten çıkar.',
    'Points unlock gradually as you complete the 14-day closed beta QA checkpoints.'
  ],
  'how.processTitle': ['4 Adımlı Test Süreci', '4-Step Beta Flow'],
  'how.p1Title': ['1. Katılım ve Teminat', '1. Entry & Commitment'],
  'how.p1Body': [
    'Keşfet havuzundan veya gruplardan katılın; ödül puanları kontrol günlerine göre emanette ayrılır.',
    'Join from Discover or Groups; reward points are reserved in escrow across your check days.'
  ],
  'how.p2Title': ['2. Ara Kontroller (Gün 4 / 7 / 11 / 14)', '2. Checkpoints (Day 4 / 7 / 11 / 14)'],
  'how.p2Body': [
    'Belirlenen günlerde uygulamayı açıp güncel ekran görüntüsü ve kısa QA notu paylaşın.',
    'Open the app on scheduled days and share a fresh screenshot with short QA feedback.'
  ],
  'how.p3Title': ['3. Otomatik Sistem Doğrulaması', '3. Automatic System Verification'],
  'how.p3Body': [
    'Kontroller sistem kurallarıyla otomatik değerlendirilir; gerekirse 48 saatlik otomatik incelemeye alınır.',
    'Checks are evaluated automatically by system rules, with a 48-hour automatic review window when needed.'
  ],
  'how.p4Title': ['4. Puan Açılışı ve 14. Gün Raporu', '4. Points Release & Day 14 Report'],
  'how.p4Body': [
    'Gün 14 sonunda tüm kilitli puanlar açılır ve Play Console\'a kopyalanabilir QA özeti hazırlanır.',
    'At Day 14 completion all locked points unlock and a Play Console-ready QA summary is produced.'
  ],
  'how.scheduleTitle': ['Kademeli Puan ve Kontrol Takvimi', 'Staged Point & Check Schedule'],
  'how.scheduleDay': ['Gün {d}', 'Day {d}'],
  'how.scheduleNote': [
    'Pencereler {w} sa açık kalır; test başına 1 kez {g} sa telafi hakkı ve tamamlamada +{b} güven puanı bulunur.',
    'Windows stay open {w} h, with one {g} h make-up extension per test and +{b} trust on completion.'
  ],
  'how.guardTitle': ['Adalet ve Gizlilik Güvenceleri', 'Fairness & Privacy Guarantees'],
  'how.g1Title': ['Geliştirici tek başına puan yakamaz', 'Developers cannot burn points arbitrarily'],
  'how.g1Body': [
    'Tüm doğrulama ve puan serbest bırakma kararları sabit otomatik sistem kurallarıyla verilir.',
    'All verification and point release outcomes are decided by deterministic system rules.'
  ],
  'how.g2Title': ['Ham ekran görüntüleri saklanmaz', 'Raw screenshots are not stored'],
  'how.g2Body': [
    'Kontrol sırasında seçilen görsellerin ham dosyası kalıcı olarak sunucuda tutulmaz.',
    'Raw image files picked during checks are never persisted on servers.'
  ],
  'how.g3Title': ['Geniş cihaz izni istenmez', 'No intrusive device permissions'],
  'how.g3Body': [
    'Uygulama yüklü uygulamaları taramaz, geniş depolama veya galeri okuma izni talep etmez.',
    'The app does not scan installed apps or request broad storage or gallery access.'
  ],
  'how.faqTitle': ['Sık Sorulan Sorular', 'Frequently Asked Questions'],
  'how.q1': ['Neden 14 gün sürüyor?', 'Why does it take 14 days?'],
  'how.a1': [
    'Google Play Console, bireysel geliştirici hesapları için üretim erişimi öncesinde en az 12 test kullanıcısının 14 gün boyunca kesintisiz kapalı testte kalmasını şart koşar.',
    'Google Play Console requires personal developer accounts to have at least 12 testers opted into a closed test continuously for 14 days before production access.'
  ],
  'how.q2': ['Bir kontrol gününü kaçırırsam ne olur?', 'What happens if I miss a check day?'],
  'how.a2': [
    'Her testte 1 kez kullanılabilen 12 saatlik telafi penceresi otomatik açılır. Telafi hakkı yoksa veya süresi dolarsa kalan kilitli puan yanar ve güven skoru düşer.',
    'A one-time 12-hour make-up window opens automatically per test. If already used or expired, remaining locked points are forfeited and trust decreases.'
  ],
  'how.q3': ['Geliştirici geri bildirimime itiraz edip puanımı silebilir mi?', 'Can a developer object and delete my points?'],
  'how.a3': [
    'Hayır. Geliştirici tek başına onay veya itiraz kararı verip puanınızı silemez; tüm kontroller otomatik sistem doğrulama kurallarına göre sonuçlanır.',
    'No. Developers cannot manually approve or delete your points; every check resolves via automatic system verification rules.'
  ],
  'how.q4': ['Ekran görüntülerim kalıcı olarak saklanıyor mu?', 'Are my screenshots stored permanently?'],
  'how.a4': [
    'Hayır. Doğrulama yalnızca cihaz içi özet ve zaman sinyaliyle yapılır; ham ekran görüntüsü kalıcı olarak depolanmaz.',
    'No. Verification uses on-device summary and timestamp signals; raw screenshots are never stored permanently.'
  ],
  'how.q5': ['Uygulama ücretli mi?', 'Is the app paid?'],
  'how.a5': [
    'Hayır, şu anda tamamen ücretsiz puan tabanlı topluluk QA modeliyle çalışır. Başka geliştiricilerin uygulamalarını test ederek kazandığınız puanlarla kendi uygulamanızı listelersiniz.',
    'No, it currently runs free on a points-based community QA model. You earn points by testing other developers\' apps and use them to list your own.'
  ],
  'how.step1Title': ['1. Kapalı Betaya Katıl', '1. Join a Closed Beta'],
  'how.step1Body': [
    'Keşfet havuzundan bir uygulama seç, test grubuna katıl ve 12 saat içinde ilk kurulum doğrulamasını tamamla.',
    'Pick an app from Discover, join the test group, and complete initial verification within 12 hours.'
  ],
  'how.step2Title': ['2. Kontrol Günlerini Tamamla', '2. Complete Checkpoints'],
  'how.step2Body': [
    'Gün 1 (%10), Gün 4 (%15), Gün 7 (%20), Gün 11 (%20) ve Gün 14 (%35) pencerelerinde gerçek kullanım ve QA geri bildirimi gönder.',
    'Submit real usage and QA feedback at Day 1 (10%), Day 4 (15%), Day 7 (20%), Day 11 (20%), and Day 14 (35%).'
  ],
  'how.step3Title': ['3. Telafi ve Güven Skoru', '3. Grace Window & Trust Score'],
  'how.step3Body': [
    'Her kontrol 24 saat açıktır; test boyunca 1 kez 12 saatlik telafi hakkın bulunur. Zamanında tamamlama güven skorunu artırır.',
    'Each checkpoint stays open for 24 hours with one 12-hour grace extension per test. Completing on time builds your trust score.'
  ],
  'how.pointsSummary': ['Mevcut Puan Durumun', 'Your Current Points'],
  'groups.subtitle': ['Aktif 14 günlük kapalı beta oturumların', 'Your active 14-day closed beta sessions'],
  'groups.tabAvailable': ['Mevcut', 'Available'],
  'groups.tabMine': ['Gruplarım', 'My Groups'],
  'groups.statusOpen': ['Kayıtlar Açık', 'Open'],
  'groups.statusActive': ['Devam Ediyor', 'In Progress'],
  'groups.statusCompleted': ['Tamamlandı', 'Completed'],
  'groups.progressOpen': ['{f} / {t} Katılım · Hedef {m} aktif testçi', '{f} / {t} Joined · Target {m} active testers'],
  'groups.progressActive': ['{f} / {t} Katılım · Gün {d} / {td}', '{f} / {t} Joined · Day {d} / {td}'],
  'groups.emptySlotTooltip': ['Boş slot', 'Open slot'],
  'groups.joinGroup': ['Gruba Katıl', 'Join Group'],
  'groups.viewDetail': ['Grup Detayını Gör', 'View Group Details'],
  'groups.fullInProgress': ['Grup Dolu (Devam Ediyor)', 'Group Full (In Progress)'],
  'groups.selectAppTitle': ['Gruba katılacak uygulamayı seç', 'Select an app to join'],
  'groups.needApp': ['Önce Uygulama Ekle', 'Add App First'],
  'groups.needAppDesc': ['Bir gruba katılmak için önce en az bir uygulamanı listeye eklemelisin.', 'Add at least one of your apps before joining a test group.'],
  'groups.joinedToast': ['Uygulama gruba eklendi.', 'App added to the group.'],
  'groups.mineEmpty': ['Henüz katıldığın bir test grubu yok.', 'You have not joined a test group yet.'],
  'groups.seeAvailable': ['Mevcut Grupları Gör', 'View Available Groups'],
  'groups.timelineTitle': ['Grup Süreci', 'Group Timeline'],
  'groups.t1Title': ['1. Grup Dolumu', '1. Group Filling'],
  'groups.t1Body': ['Uygulamalar aynı havuzda buluşur; grup dolunca süreç başlar.', 'Apps gather in one pool; the 14-day cycle begins once filled.'],
  'groups.t2Title': ['2. Kurulum ve İlk Gün', '2. Setup & Day 1'],
  'groups.t2Body': ['Her üye gruptaki uygulamaları Play Store kapalı test bağlantısından indirir.', 'Each member installs group apps from the Play Store closed test link.'],
  'groups.t3Title': ['3. 14 Günlük Kullanım', '3. 14-Day Usage'],
  'groups.t3Body': ['Gün 4, 7, 11 ve 14\'te kısa doğrulama ve geri bildirim verilir.', 'Short checks and QA feedback are shared on Days 4, 7, 11, and 14.'],
  'groups.t4Title': ['4. Tamamlama ve Rapor', '4. Completion & Report'],
  'groups.t4Body': ['Kilitli puanlar açılır, 14. gün QA özeti hazırlanır.', 'Locked points unlock and the Day 14 QA summary is prepared.'],
  'groups.rulesTitle': ['Grup Kuralları', 'Group Rules'],
  'groups.r1Title': ['Giriş Teminatı', 'Entry Pledge'],
  'groups.r1Body': ['Katılımda puan teminatı ayrılır ve kademeli olarak açılır.', 'Points are reserved at entry and released gradually.'],
  'groups.r2Title': ['Tamamlama Bonusu', 'Completion Bonus'],
  'groups.r2Body': ['14 günü eksiksiz tamamlayan hesaplara +3 güven eklenir.', 'Completing all 14 days adds +3 to your trust score.'],
  'groups.r3Title': ['Eksik Gün Kesintisi', 'Missed Day Deduction'],
  'groups.r3Body': ['Telafi hakkı dışındaki kaçırılan kontrollerde ilgili dilim yanar.', 'Missed checks beyond the make-up window forfeit that share.'],
  'groups.r4Title': ['Erken Çıkış Cezası', 'Early Exit Penalty'],
  'groups.r4Body': ['14 gün bitmeden ayrılmada kalan kilitli puan yanar, -12 güven uygulanır.', 'Leaving before Day 14 forfeits remaining locked points and -12 trust.'],
  'groups.membersTitle': ['Grup Katılımcı Uygulamaları', 'Group Member Apps'],
  'groups.myAppBadge': ['Senin Uygulaman', 'Your App'],

  // Uygulamalarım & Play Console Rehberi & Katılımcılar
  'apps.subtitle': ['Kendi uygulamalarının 14 günlük kapalı test sürecini takip et.', 'Track the 14-day closed test progress of your own apps.'],
  'apps.addBtn': ['Yeni Uygulama Ekle', 'Add New App'],
  'apps.bannerPendingTitle': ['Önce Play Console\'u Ayarla', 'Set Up Play Console First'],
  'apps.bannerProgress': ['{a}/{b} tamamlandı', '{a}/{b} completed'],
  'apps.bannerGuideBtn': ['Kurulum Rehberini Gör', 'View Setup Guide'],
  'apps.bannerReadyTitle': ['Play Console Kurulumu Tamamlandı', 'Play Console Setup Completed'],
  'apps.bannerReadySub': ['Tüm temel kapalı test adımları hazır görünüyor.', 'All core closed test steps are marked ready.'],
  'apps.empty': ['Henüz eklenmiş bir uygulaman yok.', 'You have not added any apps yet.'],
  'apps.statusActive': ['Aktif', 'Active'],
  'apps.statusPaused': ['Duraklatıldı', 'Paused'],
  'apps.statusCompleted': ['Tamamlandı', 'Completed'],
  'apps.testersProgress': ['{a} / {b} Testçi', '{a} / {b} Testers'],
  'apps.participantsBtn': ['Katılımcılar', 'Participants'],
  'apps.reportBtn': ['QA Raporu', 'QA Report'],
  'apps.pauseAction': ['Testi Duraklat', 'Pause Listing'],
  'apps.resumeAction': ['Testi Sürdür', 'Resume Listing'],
  'apps.pausedToast': ['Uygulama listesi geçici olarak duraklatıldı.', 'App listing paused temporarily.'],
  'apps.resumedToast': ['Uygulama tekrar test havuzuna açıldı.', 'App listing resumed.'],
  'apps.qaReportTitle': ['Uygulama QA Raporu', 'App QA Report'],
  'guide.title': ['Play Console Kurulum Rehberi', 'Play Console Setup Guide'],
  'guide.progress': ['{a} / {b} adım tamamlandı', '{a} / {b} steps completed'],
  'guide.s1Title': ['1. Kapalı test kanalını ve testçi grubunu oluştur', '1. Create closed test track and tester group'],
  'guide.s1Desc': ['Play Console > Test ve Yayınla > Test > Kapalı test yolundan yeni bir test kanalı aç ve testçi e-posta veya Google Grup listesini tanımla.', 'In Play Console > Test and release > Testing > Closed testing, create a track and assign your tester list or Google Group.'],
  'guide.s2Title': ['2. Hedef ülke ve bölgeleri seç', '2. Select target countries and regions'],
  'guide.s2Desc': ['Ülkeler/bölgeler sekmesinden test kullanıcılarının uygulamayı indirebileceği ülkeleri işaretle ve kaydet.', 'Open Countries/regions on the track, select where testers can download your app, and save.'],
  'guide.s3Title': ['3. Test sürümünü (AAB) yükleyip incelemeye gönder', '3. Upload test release (AAB) and send for review'],
  'guide.s3Desc': ['Uygulama paketini yükle, sürüm notlarını ekle ve Google Play incelemesine göndererek kanalın yayına geçmesini bekle.', 'Upload your App Bundle, add release notes, and submit for Google Play review until the track is live.'],
  'guide.s4Title': ['4. Kapalı test katılım bağlantısını (Web\'de katıl) kopyala', '4. Copy closed test opt-in link (Join on the web)'],
  'guide.s4Desc': ['Test kullanıcıları sekmesindeki "Web\'de katıl" bağlantısını kopyalayıp uygulamayı burada listelerken ekle.', 'Copy the "Join on the web" link under the Testers tab and attach it when adding your app here.'],
  'guide.doneHint': ['Harika! Tüm adımlar işaretlendi. Uygulamalarım ekranına dönebilirsin.', 'All steps checked! You can return to My Apps.'],
  'addApp.title': ['Yeni Uygulama Ekle', 'Add New App'],
  'addApp.previewLabel': ['Uygulama Rozeti Önizleme', 'App Badge Preview'],
  'addApp.pickIcon': ['İkon seç', 'Pick icon'],
  'addApp.pickColor': ['Renk seç', 'Pick color'],
  'addApp.name': ['Uygulama adı', 'App name'],
  'addApp.developer': ['Geliştirici / stüdyo adı', 'Developer / studio name'],
  'addApp.category': ['Kategori', 'Category'],
  'addApp.playLink': ['Play Store kapalı test bağlantısı (isteğe bağlı)', 'Play Store closed test link (optional)'],
  'addApp.playLinkHint': ['https://play.google.com/apps/testing/...', 'https://play.google.com/apps/testing/...'],
  'addApp.note': ['Kısa test notu', 'Short test note'],
  'addApp.noteHint': ['Örn: Kayıt olmadan temel ekranları ve bildirimleri deneyin.', 'e.g. Try core screens and notifications without signing up.'],
  'addApp.submit': ['Uygulamayı Listeye Ekle', 'Add App to List'],
  'addApp.errName': ['Uygulama adı en az 2 karakter olmalı.', 'App name must be at least 2 characters.'],
  'addApp.errDev': ['Geliştirici veya stüdyo adını gir.', 'Enter a developer or studio name.'],
  'addApp.errPlayLink': ['Bağlantı girildiyse https://play.google.com/ ile başlamalıdır.', 'If provided, the link must start with https://play.google.com/.'],
  'addApp.added': ['Uygulama listeye eklendi.', 'App added to your list.'],
  'participants.title': ['Katılımcılar', 'Participants'],
  'participants.infoStrip': ['Doğrulamalar ve puan kararları otomatik sistem kurallarıyla yapılır.', 'Verifications and point decisions are handled automatically by system rules.'],
  'participants.empty': ['Bu uygulamaya henüz katılımcı eklenmedi.', 'No participants have joined this app yet.'],
  'participants.rowTitle': ['Katılımcı #{n}', 'Participant #{n}'],
  'participants.dayProgress': ['Gün {a} / {b}', 'Day {a} / {b}'],
  'participants.statusVerified': ['Doğrulandı', 'Verified'],
  'participants.statusReview': ['Sistem İncelemesinde', 'Under System Review'],
  'participants.statusDelayed': ['Gecikmede', 'Overdue'],
  'participants.statusCompleted': ['Tamamlandı', 'Completed'],
  'participants.crashNote': ['Çökme bildirimi', 'Crash reported'],
  'participants.freezeNote': ['Donma bildirimi', 'Freeze reported'],
  'participants.reportBtn': ['Bildir', 'Report'],
  'topbar.notifications': ['Kontrol bildirimleri', 'Checkpoint alerts'],
  'topbar.howItWorks': ['Puanlar nasıl çalışır', 'How points work'],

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
    'Ham ekran görüntüleri kalıcı saklanmaz; yalnızca güvenli algısal özet ve doğrulama özeti tutulur. Geniş cihaz izinleri istenmez.',
    'Raw screenshots are never stored permanently; only a perceptual summary and verification decision are kept. No intrusive permissions.'
  ],

  // Giriş / Kayıt
  'auth.heading': ['Kapalı Beta QA', 'Closed Beta QA'],
  'auth.subheading': [
    'Kapalı beta testlerini ve geri bildirimleri tek yerden yönetin.',
    'Manage closed beta tests and QA feedback in one place.'
  ],
  'auth.signIn': ['Giriş Yap', 'Sign In'],
  'auth.register': ['Kayıt Ol', 'Create Account'],
  'auth.name': ['Görünen ad (isteğe bağlı)', 'Display name (optional)'],
  'auth.email': ['E-posta', 'Email'],
  'auth.emailHint': ['isim@alanadi.com', 'name@domain.com'],
  'auth.password': ['Şifre', 'Password'],
  'auth.passwordHint': ['En az 6 karakter', 'At least 6 characters'],
  'auth.or': ['veya', 'or'],
  'auth.google': ['Google ile Devam Et', 'Continue with Google'],
  'auth.errEmail': ['Geçerli bir e-posta adresi gir.', 'Enter a valid email address.'],
  'auth.errPassword': ['Şifre en az 6 karakter olmalı.', 'Password must be at least 6 characters.'],
  'auth.errExists': ['Bu e-posta zaten kayıtlı. Giriş yapmayı dene.', 'This email is already registered. Try signing in.'],
  'auth.errWrongPass': ['Şifre hatalı.', 'Incorrect password.'],
  'auth.errGeneric': ['Oturum açılamadı.', 'Could not sign in.'],
  'auth.errNetwork': ['Sunucuya bağlanılamadı. İnternet bağlantını kontrol et.', 'Could not connect to server. Check your internet connection.'],
  'auth.errGoogleNotConfigured': ['Google ile giriş şu an kullanılamıyor. E-posta ve şifre ile devam edebilirsiniz.', 'Google sign-in is currently unavailable. Please continue with email and password.'],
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
