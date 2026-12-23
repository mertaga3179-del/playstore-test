import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../apps/play_console_guide_screen.dart';
import '../report/qa_reports_screen.dart';
import '../settings/settings_screen.dart';
import 'how_it_works_screen.dart';

/// Sekme 4 — Sade Profil merkezi (kutu içinde kutu olmadan ince ayırıcılı doğal düzen).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String _initials(String name, String email) {
    final clean = name.trim();
    if (clean.isNotEmpty) {
      final parts = clean.split(RegExp(r'\s+'));
      if (parts.length >= 2 &&
          parts[0].isNotEmpty &&
          parts[1].isNotEmpty) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return clean[0].toUpperCase();
    }
    if (email.trim().isNotEmpty) return email.trim()[0].toUpperCase();
    return 'B';
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final user = app.currentUser;
    final displayName = (user?.displayName.trim().isNotEmpty ?? false)
        ? user!.displayName.trim()
        : context.t('profile.defaultName');
    final email = user?.email ?? '';
    final ready = app.isPlayConsoleReady;

    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 32),
      children: [
        // Sade üst profil başlığı
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.surfaceElevated,
                ),
                child: Text(
                  _initials(displayName, email),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: c.accent,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 13,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const HairlineDivider(),

        // Tek sade 3'lü rakam satırı (Puan · Teminat · Güven)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          child: Row(
            children: [
              _MetricCell(
                label: context.t('profile.available'),
                value: '${app.wallet.available}',
                color: c.textPrimary,
              ),
              Container(width: 1, height: 32, color: c.borderSubtle),
              _MetricCell(
                label: context.t('profile.locked'),
                value: '${app.wallet.locked}',
                color: c.textSecondary,
              ),
              Container(width: 1, height: 32, color: c.borderSubtle),
              _MetricCell(
                label: context.t('profile.trust'),
                value: app.wallet.hasTrustScore
                    ? '${app.wallet.trust}%'
                    : context.t('wallet.trustNew'),
                color: c.accent,
              ),
            ],
          ),
        ),
        const HairlineDivider(),

        // İnce ayırıcılı doğal menü satırları
        ListRow(
          leading: Icon(Icons.auto_graph_rounded, size: 22, color: c.textSecondary),
          title: context.t('profile.menuHow'),
          trailing: Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const HowItWorksScreen(),
            ),
          ),
        ),
        const HairlineDivider(indent: 52, endIndent: 16),
        ListRow(
          leading: Icon(Icons.checklist_rounded, size: 22, color: c.textSecondary),
          title: context.t('profile.menuGuide'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusDot(
                label: ready
                    ? context.t('profile.guideReady')
                    : context.t('profile.guideSteps', {
                        'a': '${app.playConsoleCompletedCount}',
                      }),
                color: ready ? c.statusSuccess : c.statusWarn,
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
            ],
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const PlayConsoleGuideScreen(),
            ),
          ),
        ),
        const HairlineDivider(indent: 52, endIndent: 16),
        ListRow(
          leading: Icon(Icons.assessment_outlined, size: 22, color: c.textSecondary),
          title: context.t('profile.menuReports'),
          trailing: Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const QaReportsScreen(),
            ),
          ),
        ),
        const HairlineDivider(indent: 52, endIndent: 16),
        ListRow(
          leading: Icon(Icons.settings_outlined, size: 22, color: c.textSecondary),
          title: context.t('profile.menuSettings'),
          trailing: Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const SettingsScreen(),
            ),
          ),
        ),
        const HairlineDivider(),
        ListRow(
          leading: Icon(Icons.logout_rounded, size: 22, color: c.statusError),
          title: context.t('account.signOut'),
          onTap: app.signOut,
        ),
      ],
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: kMono.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
