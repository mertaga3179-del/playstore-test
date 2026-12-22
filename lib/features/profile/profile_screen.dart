import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../apps/play_console_guide_screen.dart';
import '../report/qa_reports_screen.dart';
import '../settings/settings_screen.dart';
import 'how_it_works_screen.dart';

/// Sekme 4 — Profil merkezi (kullanıcı özeti, bakiye/güven ve net alt sayfa yönlendirmeleri).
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Yumuşak lacivert-mor gradyanlı profil kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1A2847),
                Color(0xFF281C44),
              ],
            ),
            border: Border.all(
              color: c.accentPurple.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _initials(displayName, email),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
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
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFFCBD5E1),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3'lü temiz özet kartı
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Row(
            children: [
              _SummaryMetric(
                label: context.t('profile.available'),
                value: '${app.wallet.available}',
                color: c.accentAmber,
              ),
              Container(width: 1, height: 36, color: c.borderSubtle),
              _SummaryMetric(
                label: context.t('profile.locked'),
                value: '${app.wallet.locked}',
                color: c.accentBlueLight,
              ),
              Container(width: 1, height: 36, color: c.borderSubtle),
              _SummaryMetric(
                label: context.t('profile.trust'),
                value: '${app.wallet.trust}%',
                color: c.accentGreen,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Menü satırları
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _ProfileMenuRow(
                icon: Icons.grid_view_rounded,
                iconColor: c.accentBlueLight,
                title: context.t('profile.menuApps'),
                onTap: () => app.goTab(2),
              ),
              Divider(height: 1, color: c.borderSubtle),
              _ProfileMenuRow(
                icon: Icons.auto_graph_rounded,
                iconColor: c.accentPurple,
                title: context.t('profile.menuHow'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HowItWorksScreen(),
                  ),
                ),
              ),
              Divider(height: 1, color: c.borderSubtle),
              _ProfileMenuRow(
                icon: Icons.checklist_rounded,
                iconColor: ready ? c.accentGreen : c.accentAmber,
                title: context.t('profile.menuGuide'),
                trailingBadge: StatusPill(
                  ready
                      ? context.t('profile.guideReady')
                      : context.t('profile.guideSteps', {
                          'a': '${app.playConsoleCompletedCount}',
                        }),
                  color: ready ? c.accentGreen : c.accentAmber,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PlayConsoleGuideScreen(),
                  ),
                ),
              ),
              Divider(height: 1, color: c.borderSubtle),
              _ProfileMenuRow(
                icon: Icons.assessment_rounded,
                iconColor: c.accentGreen,
                title: context.t('profile.menuReports'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const QaReportsScreen(),
                  ),
                ),
              ),
              Divider(height: 1, color: c.borderSubtle),
              _ProfileMenuRow(
                icon: Icons.settings_rounded,
                iconColor: c.textSecondary,
                title: context.t('profile.menuSettings'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Çıkış Yap butonu
        OutlinedButton.icon(
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: Text(context.t('account.signOut')),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            foregroundColor: c.accentRed,
            backgroundColor: c.accentRed.withValues(alpha: 0.08),
            side: BorderSide(color: c.accentRed.withValues(alpha: 0.4)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.controlRadius),
            ),
          ),
          onPressed: app.signOut,
        ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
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
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
    this.trailingBadge,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;
  final Widget? trailingBadge;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
            ),
            if (trailingBadge != null) ...[
              const SizedBox(width: 8),
              trailingBadge!,
            ],
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: c.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}
