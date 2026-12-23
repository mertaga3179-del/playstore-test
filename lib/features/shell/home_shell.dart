import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../apps/my_apps_screen.dart';
import '../discover/discover_screen.dart';
import '../groups/groups_screen.dart';
import '../profile/how_it_works_screen.dart';
import '../profile/profile_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _titleKeys = [
    'nav.discover',
    'nav.groups',
    'nav.myApps',
    'nav.profile',
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _SharedTopBar(
              title: context.t(_titleKeys[app.tab]),
              points: app.wallet.available,
              hasAlert: app.hasPendingAlert,
              onBellTap: () => app.goTab(1),
              onPointsTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HowItWorksScreen(),
                ),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: app.tab,
                children: const [
                  DiscoverScreen(),
                  GroupsScreen(),
                  MyAppsScreen(),
                  ProfileScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.navBg,
          border: Border(top: BorderSide(color: c.navBorder, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                _NavTabItem(
                  icon: Icons.home_rounded,
                  label: context.t('nav.discover'),
                  selected: app.tab == 0,
                  onTap: () => app.goTab(0),
                ),
                _NavTabItem(
                  icon: Icons.groups_rounded,
                  label: context.t('nav.groups'),
                  selected: app.tab == 1,
                  onTap: () => app.goTab(1),
                ),
                _NavTabItem(
                  icon: Icons.grid_view_rounded,
                  label: context.t('nav.myApps'),
                  selected: app.tab == 2,
                  onTap: () => app.goTab(2),
                ),
                _NavTabItem(
                  icon: Icons.person_rounded,
                  label: context.t('nav.profile'),
                  selected: app.tab == 3,
                  onTap: () => app.goTab(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SharedTopBar extends StatelessWidget {
  const _SharedTopBar({
    required this.title,
    required this.points,
    required this.hasAlert,
    required this.onBellTap,
    required this.onPointsTap,
  });

  final String title;
  final int points;
  final bool hasAlert;
  final VoidCallback onBellTap;
  final VoidCallback onPointsTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      decoration: BoxDecoration(
        color: c.scaffold,
        border: Border(bottom: BorderSide(color: c.borderSubtle, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: c.textPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: context.t('topbar.notifications'),
            onPressed: onBellTap,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  size: 23,
                  color: hasAlert ? c.textPrimary : c.textSecondary,
                ),
                if (hasAlert)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: c.accentAmber,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.scaffold, width: 1.2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          PointsPillBadge(
            points: points,
            unitLabel: context.t('common.pts'),
            tooltip: context.t('topbar.howItWorks'),
            onTap: onPointsTap,
          ),
        ],
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = selected ? c.accentBlueLight : c.textMuted;

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: Material(
          color: selected
              ? c.accent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 22, color: fg),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
