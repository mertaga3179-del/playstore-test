import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/services/version_checker.dart';
import '../../core/theme/app_theme.dart';
import '../apps/my_apps_screen.dart';
import '../discover/discover_screen.dart';
import '../groups/groups_screen.dart';
import '../notifications/force_update_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/how_it_works_screen.dart';
import '../profile/profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _titleKeys = [
    'nav.discover',
    'nav.groups',
    'nav.myApps',
    'nav.profile',
  ];

  bool _pushDialogScheduled = false;

  void _selectTab(BuildContext context, int index) {
    final app = context.app;
    if (app.tab == index) return;
    HapticFeedback.selectionClick();
    app.goTab(index);
  }

  void _openNotifications(BuildContext context) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
    );
  }

  void _maybePromptPushPermission() {
    if (_pushDialogScheduled) return;
    final app = context.app;
    if (!app.shouldPromptPushPermission) return;
    // Yalnızca gerçek FCM destekleyen mobil cihazda veya kullanıcı yeni giriş yaptığında
    // tek seferlik açıklayıcı izin diyaloğu göster (testlerde pushService.isAvailable false ise rahatsız etme).
    if (!app.pushService.isAvailable) return;
    _pushDialogScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final allow = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final c = AppColors.of(ctx);
          return AlertDialog(
            backgroundColor: c.surfaceCard,
            title: Text(ctx.t('notif.permTitle')),
            content: Text(ctx.t('notif.permBody')),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(ctx.t('notif.permLater')),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(ctx.t('notif.permAllow')),
              ),
            ],
          );
        },
      );
      if (!mounted) return;
      await context.app.markPushPromptHandled(
        requestSystemPermission: allow == true,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);

    // Minimum sürüm altındaysa zorunlu güncelleme ekranı gösterilir.
    final vConfig = app.versionConfig;
    if (vConfig != null && app.versionStatus == AppVersionStatus.forceUpdate) {
      return ForceUpdateScreen(config: vConfig);
    }

    _maybePromptPushPermission();

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          // Prototipteki üst-sağ yumuşak indigo ortam parıltısı (`.app-ambient`)
          Positioned(
            top: -110,
            right: -70,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      c.accent.withValues(alpha: c.isDark ? 0.14 : 0.09),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.72],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _SharedTopBar(
                  title: context.t(_titleKeys[app.tab]),
                  points: app.wallet.available,
                  unreadCount: app.unreadNotificationCount,
                  hasAlert: app.hasPendingAlert || app.unreadNotificationCount > 0,
                  onBellTap: () => _openNotifications(context),
                  onPointsTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HowItWorksScreen(),
                    ),
                  ),
                ),
                if (vConfig != null &&
                    app.versionStatus == AppVersionStatus.optionalUpdate &&
                    !app.updateBannerDismissed)
                  OptionalUpdateBanner(
                    config: vConfig,
                    onUpdate: () => app.handleNotificationRoute('update'),
                    onDismiss: app.dismissUpdateBanner,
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
          // Prototipteki buzlu cam (`BackdropFilter`) yüzen 4 sekmeli alt navigasyon
          Positioned(
            left: 12,
            right: 12,
            bottom: 0,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 10),
              child: _FrostedBottomNav(
                currentIndex: app.tab,
                labels: [
                  context.t('nav.discover'),
                  context.t('nav.groups'),
                  context.t('nav.myApps'),
                  context.t('nav.profile'),
                ],
                onSelect: (idx) => _selectTab(context, idx),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SharedTopBar extends StatelessWidget {
  const _SharedTopBar({
    required this.title,
    required this.points,
    required this.unreadCount,
    required this.hasAlert,
    required this.onBellTap,
    required this.onPointsTap,
  });

  final String title;
  final int points;
  final int unreadCount;
  final bool hasAlert;
  final VoidCallback onBellTap;
  final VoidCallback onPointsTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: c.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          PointsPillBadge(
            points: points,
            unitLabel: context.t('common.pts'),
            tooltip: context.t('topbar.howItWorks'),
            onTap: onPointsTap,
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Material(
                color: c.surfaceCard,
                shape: CircleBorder(
                  side: BorderSide(color: c.borderSubtle, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onBellTap,
                  customBorder: const CircleBorder(),
                  child: Tooltip(
                    message: context.t('topbar.notifications'),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 21,
                            color: hasAlert ? c.textPrimary : c.textSecondary,
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 4,
                              top: 4,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: c.accent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: c.surfaceCard,
                                    width: 1.4,
                                  ),
                                ),
                                child: Text(
                                  unreadCount > 9 ? '9+' : '$unreadCount',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            )
                          else if (hasAlert)
                            Positioned(
                              right: 9,
                              top: 9,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: c.statusWarn,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: c.surfaceCard,
                                    width: 1.4,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FrostedBottomNav extends StatelessWidget {
  const _FrostedBottomNav({
    required this.currentIndex,
    required this.labels,
    required this.onSelect,
  });

  final int currentIndex;
  final List<String> labels;
  final ValueChanged<int> onSelect;

  static const _icons = [
    Icons.explore_outlined,
    Icons.groups_outlined,
    Icons.grid_view_outlined,
    Icons.person_outline_rounded,
  ];

  static const _activeIcons = [
    Icons.explore_rounded,
    Icons.groups_rounded,
    Icons.grid_view_rounded,
    Icons.person_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final navRadius = BorderRadius.circular(AppTheme.navRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: navRadius,
        boxShadow: [
          BoxShadow(
            color: c.isDark
                ? const Color(0x8C000000)
                : const Color(0x1F0F172A),
            blurRadius: 34,
            spreadRadius: -10,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: navRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: c.navBg,
              borderRadius: navRadius,
              border: Border.all(color: c.navBorder, width: 1),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / 4;
                return Stack(
                  children: [
                    // Kayan aktif sekme kapsülü (`.nav-indicator`)
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      left: itemWidth * currentIndex,
                      top: 0,
                      bottom: 0,
                      width: itemWidth,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            borderRadius: BorderRadius.circular(
                              AppTheme.navIndicatorRadius,
                            ),
                            border: Border.all(color: c.accentBorder, width: 1),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < 4; i++)
                          _NavTabItem(
                            icon: i == currentIndex
                                ? _activeIcons[i]
                                : _icons[i],
                            label: labels[i],
                            selected: i == currentIndex,
                            onTap: () => onSelect(i),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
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
    final fg = selected ? c.accent : c.textSecondary;

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.navIndicatorRadius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 21, color: fg),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
