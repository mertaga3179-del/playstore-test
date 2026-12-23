import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../apps/play_console_guide_screen.dart';
import '../report/qa_reports_screen.dart';
import '../settings/settings_screen.dart';
import 'how_it_works_screen.dart';

/// Sekme 4 — Prototip tasarımına uygun Profil merkezi.
/// Güven Puanı kaynağı (`app.reputation`) `Gruplar` sekmesiyle %100 aynıdır.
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
    return 'BK';
  }

  /// Sonraki Güven Puanı kademesini (hedef GP, kademe adı anahtarı, sonraki giriş puanı) hesaplar.
  ({int nextTarget, String nextTierKey, int nextEntry, int prevFloor})?
      _nextTierInfo(int rep) {
    if (rep >= 200) return null;
    if (rep >= 150) {
      final t = AppEconomy.entryTermsForReputation(200);
      return (
        nextTarget: 200,
        nextTierKey: t.tier.labelKey,
        nextEntry: t.entryPoints,
        prevFloor: 150,
      );
    }
    if (rep >= 80) {
      final t = AppEconomy.entryTermsForReputation(150);
      return (
        nextTarget: 150,
        nextTierKey: t.tier.labelKey,
        nextEntry: t.entryPoints,
        prevFloor: 80,
      );
    }
    if (rep >= 60) {
      final t = AppEconomy.entryTermsForReputation(80);
      return (
        nextTarget: 80,
        nextTierKey: t.tier.labelKey,
        nextEntry: t.entryPoints,
        prevFloor: 60,
      );
    }
    if (rep >= 20) {
      final t = AppEconomy.entryTermsForReputation(60);
      return (
        nextTarget: 60,
        nextTierKey: t.tier.labelKey,
        nextEntry: t.entryPoints,
        prevFloor: 20,
      );
    }
    final t = AppEconomy.entryTermsForReputation(20);
    return (
      nextTarget: 20,
      nextTierKey: t.tier.labelKey,
      nextEntry: t.entryPoints,
      prevFloor: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final user = app.currentUser;
    final displayName = (user?.displayName.trim().isNotEmpty ?? false)
        ? user!.displayName.trim()
        : context.t('profile.defaultName');
    final rawEmail = user?.email.trim() ?? '';
    final subtitleText =
        rawEmail.isNotEmpty ? rawEmail : context.t('profile.localAccount');
    final ready = app.isPlayConsoleReady;

    final rep = app.reputation;
    final terms = app.groupEntryTerms;
    final tierLabel = context.t(terms.tier.labelKey);
    final repUnit = context.t('rep.unit');
    final nextInfo = _nextTierInfo(rep);

    final double progressRatio = nextInfo == null
        ? 1.0
        : (rep / nextInfo.nextTarget).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 112),
      children: [
        // 1) Profil başlık kartı (58x58 indigo->zümrüt monogram + ad + e-posta + GP rozeti)
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF6366F1), Color(0xFF10B981)],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x806366F1),
                      blurRadius: 22,
                      spreadRadius: -8,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Text(
                  _initials(displayName, rawEmail),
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
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RewardChip.emerald(
                      context,
                      '$tierLabel · $rep $repUnit',
                      mono: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2) 3'lü istatistik kartı (Puan · Teminat · GP)
        Row(
          children: [
            Expanded(
              child: _ProfileStatTile(
                value: '${app.wallet.available}',
                label: context.t('profile.available'),
                valueColor: c.textPrimary,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _ProfileStatTile(
                value: '${app.wallet.locked}',
                label: context.t('profile.locked'),
                valueColor: c.textPrimary,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _ProfileStatTile(
                value: '$rep $repUnit',
                label: context.t('profile.trust'),
                valueColor: terms.canJoin ? c.statusSuccess : c.statusError,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 3) Güven Puanı ilerleme kartı
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      nextInfo == null
                          ? context.t('profile.maxTierTitle')
                          : context.t('profile.nextTierTitle', {
                              'tier': context.t(nextInfo.nextTierKey),
                            }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      nextInfo == null
                          ? '$rep $repUnit'
                          : '$rep / ${nextInfo.nextTarget} $repUnit',
                      style: kMono.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: c.accent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _GradientProgressBar(
                value: progressRatio,
                colors: [const Color(0xFF818CF8), c.accent],
              ),
              const SizedBox(height: 8),
              Text(
                nextInfo == null
                    ? context.t('profile.maxTierHint', {
                        'entry': '${terms.entryPoints}',
                      })
                    : context.t('profile.nextTierHint', {
                        'need': '${(nextInfo.nextTarget - rep).clamp(0, 999)}',
                        'entry': '${nextInfo.nextEntry}',
                      }),
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4) Yumuşak renkli ikonlu menü grubu (`.menu-group`)
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _ProfileMenuRow(
                icon: Icons.help_outline_rounded,
                iconBg: c.accentSoft,
                iconFg: c.accent,
                title: context.t('profile.menuHow'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HowItWorksScreen(),
                  ),
                ),
              ),
              const HairlineDivider(indent: 62, endIndent: 16),
              _ProfileMenuRow(
                icon: Icons.checklist_rounded,
                iconBg: c.warnSoft,
                iconFg: c.statusWarn,
                title: context.t('profile.menuGuide'),
                trailing: ready
                    ? RewardChip.emerald(context, context.t('profile.guideReady'))
                    : RewardChip.amber(
                        context,
                        context.t('profile.guideSteps', {
                          'a': '${app.playConsoleCompletedCount}',
                        }),
                        mono: true,
                      ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PlayConsoleGuideScreen(),
                  ),
                ),
              ),
              const HairlineDivider(indent: 62, endIndent: 16),
              _ProfileMenuRow(
                icon: Icons.description_outlined,
                iconBg: c.successSoft,
                iconFg: c.statusSuccess,
                title: context.t('profile.menuReports'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const QaReportsScreen(),
                  ),
                ),
              ),
              const HairlineDivider(indent: 62, endIndent: 16),
              _ProfileMenuRow(
                icon: Icons.settings_outlined,
                iconBg: c.surfaceElevated,
                iconFg: c.textBody,
                title: context.t('profile.menuSettings'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
              const HairlineDivider(indent: 62, endIndent: 16),
              _ProfileMenuRow(
                icon: Icons.logout_rounded,
                iconBg: c.errorSoft,
                iconFg: c.statusError,
                title: context.t('account.signOut'),
                titleColor: c.statusError,
                showChevron: false,
                onTap: () {
                  HapticFeedback.selectionClick();
                  app.signOut();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileStatTile extends StatelessWidget {
  const _ProfileStatTile({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: kMono.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.onTap,
    this.trailing,
    this.titleColor,
    this.showChevron = true,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;
  final Color? titleColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: iconFg),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: titleColor ?? c.textPrimary,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ] else if (showChevron) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: c.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GradientProgressBar extends StatelessWidget {
  const _GradientProgressBar({
    required this.value,
    required this.colors,
  });

  final double value;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      height: 7,
      decoration: BoxDecoration(
        color: c.surfaceTrack,
        borderRadius: BorderRadius.circular(999),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              width: constraints.maxWidth * value.clamp(0.0, 1.0),
              height: 7,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(colors: colors),
              ),
            ),
          );
        },
      ),
    );
  }
}
