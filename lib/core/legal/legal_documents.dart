// Saf Dart yasal metin üreticisi (TR / EN).
import '../../models/models.dart';
import '../app_config.dart';

enum LegalDocType { privacyPolicy, termsOfUse }

class LegalSection {
  const LegalSection({required this.heading, required this.body});
  final String heading;
  final String body;
}

class LegalDocument {
  const LegalDocument({
    required this.title,
    required this.updatedLabel,
    required this.sections,
  });

  final String title;
  final String updatedLabel;
  final List<LegalSection> sections;

  String toPlainText() {
    final b = StringBuffer();
    b.writeln(title);
    b.writeln(updatedLabel);
    for (final s in sections) {
      b.writeln();
      b.writeln(s.heading);
      b.writeln(s.body);
    }
    return b.toString().trimRight();
  }
}

class LegalDocumentBuilder {
  LegalDocumentBuilder._();

  static LegalDocument build(LegalDocType type, AppLang lang) {
    return switch (type) {
      LegalDocType.privacyPolicy => _privacy(lang),
      LegalDocType.termsOfUse => _terms(lang),
    };
  }

  static LegalDocument _privacy(AppLang lang) {
    final hasEmail = AppConfig.isConfiguredPublicValue(AppConfig.supportEmail);
    final hasDelUrl =
        AppConfig.isConfiguredPublicValue(AppConfig.accountDeletionInfoUrl);

    if (lang == AppLang.tr) {
      final contactSuffix = [
        if (hasEmail) 'Destek: ${AppConfig.supportEmail}',
        if (hasDelUrl) 'Hesap silme bilgisi: ${AppConfig.accountDeletionInfoUrl}',
      ].join(' · ');

      return LegalDocument(
        title: 'Gizlilik Politikası',
        updatedLabel: '${AppConfig.appName} · Kapalı Beta QA Platformu',
        sections: [
          const LegalSection(
            heading: '1. Ham Ekran Görüntüleri Saklanmaz',
            body:
                '${AppConfig.appName}, kontrol günlerinde seçtiğiniz ekran görüntülerinin ham halini kalıcı olarak depolamaz. Doğrulama cihaz içinde 64-bit algısal özet (dHash), zaman damgası ve kısa metin sinyali üzerinden yapılır; yalnızca özet hash ve doğrulama kararı tutulur.',
          ),
          const LegalSection(
            heading: '2. 48 Saatlik Geçici Kanıt Temizliği',
            body:
                'Geliştirici incelemesine düşen geçici doğrulama kayıtları en geç 48 saat içinde otomatik olarak temizlenir. Süre sonunda geliştirici itirazı yoksa ilgili kontrol onaylanır.',
          ),
          const LegalSection(
            heading: '3. Cihaz Doğrulaması ve İzin Politikası',
            body:
                'Hesap bütünlüğü için üretim sürümünde Google Play Integrity cihaz doğrulaması ve tek yönlü cihaz özeti (device hash) planlanmaktadır. Uygulama; yüklü paket listesi (QUERY_ALL_PACKAGES), kullanım istatistiği (UsageStatsManager), geniş galeri tarama veya kesin zamanlı alarm izinlerini istemez. Ekran görüntüsü yalnızca kullanıcının seçtiği dosya üzerinden Android Photo Picker ile okunur.',
          ),
          LegalSection(
            heading: '4. Hesap Silme ve Destek',
            body: contactSuffix.isEmpty
                ? 'Profil > Ayarlar > Hesabı Sil üzerinden hesabınızı, yerel oturum verilerinizi ve planlı bildirimlerinizi istediğiniz zaman silebilirsiniz.'
                : 'Profil > Ayarlar > Hesabı Sil üzerinden hesabınızı, yerel oturum verilerinizi ve planlı bildirimlerinizi istediğiniz zaman silebilirsiniz. $contactSuffix',
          ),
        ],
      );
    }

    final contactSuffix = [
      if (hasEmail) 'Support: ${AppConfig.supportEmail}',
      if (hasDelUrl) 'Deletion info: ${AppConfig.accountDeletionInfoUrl}',
    ].join(' · ');

    return LegalDocument(
      title: 'Privacy Policy',
      updatedLabel: '${AppConfig.appName} · Closed Beta QA Platform',
      sections: [
        const LegalSection(
          heading: '1. Raw Screenshots Are Not Permanently Stored',
          body:
              '${AppConfig.appName} does not permanently store raw screenshots selected during check days. Verification runs on-device using a 64-bit perceptual hash (dHash), UTC timestamp, and brief text signal; only the summary hash and verification decision are kept.',
        ),
        const LegalSection(
          heading: '2. 48-Hour Temporary Evidence Purge',
          body:
              'Any temporary evidence record routed to developer review expires and is automatically purged within 48 hours. If uncontested after 48 hours, the checkpoint is auto-approved.',
        ),
        const LegalSection(
          heading: '3. Device Integrity & Minimal Permissions',
          body:
              'Production releases plan to use Google Play Integrity and a one-way device hash to protect test integrity. The app never requests QUERY_ALL_PACKAGES, UsageStatsManager, broad gallery scanning, or exact alarm permissions. Screenshots are read solely through the Android Photo Picker when chosen by the user.',
        ),
        LegalSection(
          heading: '4. Account Deletion & Support',
          body: contactSuffix.isEmpty
              ? 'You can delete your account, local session data, and scheduled reminders anytime under Profile > Settings > Delete Account.'
              : 'You can delete your account, local session data, and scheduled reminders anytime under Profile > Settings > Delete Account. $contactSuffix',
        ),
      ],
    );
  }

  static LegalDocument _terms(AppLang lang) {
    final hasEmail = AppConfig.isConfiguredPublicValue(AppConfig.supportEmail);
    final hasPrivacy =
        AppConfig.isConfiguredPublicValue(AppConfig.privacyPolicyUrl);
    final hasTerms = AppConfig.isConfiguredPublicValue(AppConfig.termsUrl);

    if (lang == AppLang.tr) {
      final lines = [
        if (hasEmail) 'Destek e-postası: ${AppConfig.supportEmail}',
        if (hasPrivacy) 'Gizlilik adresi: ${AppConfig.privacyPolicyUrl}',
        if (hasTerms) 'Koşullar adresi: ${AppConfig.termsUrl}',
      ];

      return LegalDocument(
        title: 'Kullanım Koşulları',
        updatedLabel: '${AppConfig.appName} · Kapalı Beta QA ve Geri Bildirim',
        sections: [
          const LegalSection(
            heading: '1. Platformun Amacı',
            body:
                '${AppConfig.appName}, geliştiricilerin Google Play 14 günlük kapalı beta test süreçlerinde gerçek kullanıcı deneyimi ve QA geri bildirimi toplaması için tasarlanmıştır. Yapay indirme veya sahte etkileşim amaçlı kullanım yasaktır.',
          ),
          const LegalSection(
            heading: '2. 14 Günlük Kontrol ve Kilitli Puan Kuralları',
            body:
                'Katılınan her kapalı beta testi Gün 1, 4, 7, 11 ve 14 kontrollerini içerir. Her kontrol 24 saatlik pencereye ve oturum başına 1 kez 12 saatlik telafi hakkına sahiptir. Gün 7 ve Gün 14 kontrollerinde gerçek çökme/donma bildirimi ve en az 20 karakterlik QA geri bildirimi zorunludur.',
          ),
          const LegalSection(
            heading: '3. Erken Ayrılma ve Hesap Silme',
            body:
                'Testten erken ayrılma veya pencereyi kaçırma durumunda kalan kilitli puan yanar, güven skoru düşer ve slot yedek havuza açılır. Hesabınızı Ayarlar bölümünden dilediğiniz zaman silebilirsiniz; silme işlemi aktif slotları ve puan bakiyelerini sıfırlar.',
          ),
          LegalSection(
            heading: '4. Destek ve İletişim',
            body: lines.isEmpty
                ? 'Uygulama içi Hesap ve Ayarlar bölümünden destek ve hesap yönetimi işlemlerine erişebilirsiniz.'
                : lines.join('\n'),
          ),
        ],
      );
    }

    final lines = [
      if (hasEmail) 'Support email: ${AppConfig.supportEmail}',
      if (hasPrivacy) 'Privacy URL: ${AppConfig.privacyPolicyUrl}',
      if (hasTerms) 'Terms URL: ${AppConfig.termsUrl}',
    ];

    return LegalDocument(
      title: 'Terms of Use',
      updatedLabel: '${AppConfig.appName} · Closed Beta QA & Feedback',
      sections: [
        const LegalSection(
          heading: '1. Purpose of the Platform',
          body:
              '${AppConfig.appName} helps developers run 14-day Google Play closed beta tests and collect real QA feedback. Artificial downloads, spam reviews, or automated farming are strictly prohibited.',
        ),
        const LegalSection(
          heading: '2. 14-Day Checkpoints & Locked Points',
          body:
              'Each closed beta test includes Day 1, 4, 7, 11, and 14 checkpoints with a 24-hour window and one 12-hour make-up extension per session. Day 7 and Day 14 require real crash/freeze reporting and at least 20 characters of QA feedback.',
        ),
        const LegalSection(
          heading: '3. Early Exit & Account Deletion',
          body:
              'Leaving early or missing a window forfeits remaining locked points, lowers trust score, and reopens the slot to the reserve pool. You may delete your account anytime in Settings, which clears active slots and point balances.',
        ),
        LegalSection(
          heading: '4. Support & Legal References',
          body: lines.isEmpty
              ? 'Support and account management controls are available in the Profile > Settings section inside the app.'
              : lines.join('\n'),
        ),
      ],
    );
  }
}
