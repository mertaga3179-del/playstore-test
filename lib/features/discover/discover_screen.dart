import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import 'discover_detail_screen.dart';

enum _DiscoverTabFilter { all, fresh, inProgress, completed }

/// Sekme 1 — Keşfet (Yalnızca Play Store'da yayındaki uygulamaların 3 adımlı hızlı testi).
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  _DiscoverTabFilter _filter = _DiscoverTabFilter.all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _filter = _DiscoverTabFilter.all;
    });
  }

  void _selectFilter(_DiscoverTabFilter next) {
    if (_filter == next) return;
    HapticFeedback.selectionClick();
    setState(() => _filter = next);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final q = _query.trim().toLowerCase();
    final todayDone = app.discoverCompletedTodayCount;
    final dailyLimit = AppEconomy.discoverDailyLimit;
    final todayEarned = todayDone * AppEconomy.discoverRewardPoints;

    final items = app.discoverItems.where((item) {
      final status = app.progressForDiscover(item.id).status;
      final matchesFilter = switch (_filter) {
        _DiscoverTabFilter.all => true,
        _DiscoverTabFilter.fresh => status == DiscoverProgressStatus.fresh,
        _DiscoverTabFilter.inProgress =>
          status == DiscoverProgressStatus.inProgress,
        _DiscoverTabFilter.completed =>
          status == DiscoverProgressStatus.completed,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return item.name.toLowerCase().contains(q) ||
          item.developer.toLowerCase().contains(q) ||
          context.t(item.categoryKey).toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 112),
      children: [
        // 1) Prototipteki Hero Günlük Test Hedefi kartı (`.hero-card`)
        _HeroDailyCard(
          done: todayDone,
          limit: dailyLimit,
          earnedToday: todayEarned,
          dailyCap: AppEconomy.discoverDailyMaxPoints,
        ),
        const SizedBox(height: 14),

        // 2) Yuvarlatılmış arama kutusu (`.search-box`)
        TextField(
          controller: _searchCtrl,
          textInputAction: TextInputAction.search,
          autocorrect: false,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.surfaceCard,
            prefixIcon: Icon(Icons.search_rounded, color: c.textSecondary),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    tooltip: context.t('discover.clearFilter'),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: c.textSecondary,
                    ),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
            hintText: context.t('discover.search'),
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          ),
        ),
        const SizedBox(height: 12),

        // 3) Kapsül filtre satırı (`.pill-row` + `.filter-pill`)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterPill(
                label: context.t('discover.all'),
                selected: _filter == _DiscoverTabFilter.all,
                onTap: () => _selectFilter(_DiscoverTabFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: context.t('discover.filterFresh'),
                selected: _filter == _DiscoverTabFilter.fresh,
                onTap: () => _selectFilter(_DiscoverTabFilter.fresh),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: context.t('discover.filterInProgress'),
                selected: _filter == _DiscoverTabFilter.inProgress,
                onTap: () => _selectFilter(_DiscoverTabFilter.inProgress),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: context.t('discover.filterCompleted'),
                selected: _filter == _DiscoverTabFilter.completed,
                onTap: () => _selectFilter(_DiscoverTabFilter.completed),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 4) Uygulama kartları (`.app-card`)
        if (app.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: LoadingView(),
          )
        else if (app.loadErrorKey != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: ErrorRetryView(
              message: context.t(app.loadErrorKey!),
              onRetry: app.refreshData,
            ),
          )
        else if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: EmptyStateView(
              message: context.t('discover.empty'),
              actionLabel: context.t('discover.clearFilter'),
              onAction: _clearFilters,
            ),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            _DiscoverAppCard(
              item: items[i],
              progress: app.progressForDiscover(items[i].id),
            ),
            if (i < items.length - 1) const SizedBox(height: 10),
          ],

        const SizedBox(height: 14),
        // 5) Prototipteki sade alt "Kendi uygulamanı ekle" satırı
        Material(
          color: c.surfaceCard,
          borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          child: InkWell(
            onTap: () => app.requestAddListing(forDiscover: true),
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                border: Border.all(color: c.borderStrong, width: 1),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, size: 18, color: c.accent),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      context.t('discover.addOwnLink'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroDailyCard extends StatelessWidget {
  const _HeroDailyCard({
    required this.done,
    required this.limit,
    required this.earnedToday,
    required this.dailyCap,
  });

  final int done;
  final int limit;
  final int earnedToday;
  final int dailyCap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ratio = limit > 0 ? (done / limit).clamp(0.0, 1.0) : 0.0;
    final radius = BorderRadius.circular(AppTheme.heroCardRadius);

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.54, 1.0],
          colors: [c.heroGradStart, c.heroGradMid, c.heroGradEnd],
        ),
        border: Border.all(
          color: const Color(0x47818CF8),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: c.isDark
                ? const Color(0x594F46E5)
                : const Color(0x6B4338CA),
            blurRadius: 34,
            spreadRadius: -14,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // Sağ üst zümrüt parıltı (`.hero-card::before`)
            Positioned(
              top: -54,
              right: -36,
              child: IgnorePointer(
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0x4710B981), Colors.transparent],
                      stops: [0.0, 0.68],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('discover.heroLabel'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xD1E2E8F0),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$done',
                                    style: kMono.copyWith(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFFF8FAFC),
                                      height: 1.05,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' / $limit',
                                    style: kMono.copyWith(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xB8CBD5E1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x3310B981),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0x5934D399),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          context.t('discover.points', {'n': '$earnedToday'}),
                          style: kMono.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFA7F3D0),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // İndigo -> Zümrüt ilerleme çubuğu (`.progress-track` / `.progress-fill`)
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0x1FFFFFFF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.easeOutCubic,
                            width: constraints.maxWidth * ratio,
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF818CF8), Color(0xFF34D399)],
                              ),
                              boxShadow: ratio > 0
                                  ? const [
                                      BoxShadow(
                                        color: Color(0x7334D399),
                                        blurRadius: 12,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        context.t('discover.dailyProgress', {
                          'a': '$done',
                          'b': '$limit',
                        }),
                        style: kMono.copyWith(
                          fontSize: 11.5,
                          color: const Color(0xC7E2E8F0),
                        ),
                      ),
                      Text(
                        context.t('discover.heroCap', {'n': '$dailyCap'}),
                        style: kMono.copyWith(
                          fontSize: 11.5,
                          color: const Color(0xC7E2E8F0),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? c.accent : c.surfaceCard,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? c.accent : c.borderSubtle,
              width: 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: c.accentGlow,
                      blurRadius: 16,
                      spreadRadius: -6,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _DiscoverAppCard extends StatelessWidget {
  const _DiscoverAppCard({
    required this.item,
    required this.progress,
  });

  final DiscoverItem item;
  final DiscoverProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final status = progress.status;

    final Widget chip = switch (status) {
      DiscoverProgressStatus.completed => RewardChip.muted(
          context,
          '✓ ${context.t('discover.rowCompleted')}',
        ),
      DiscoverProgressStatus.inProgress => RewardChip.indigo(
          context,
          context.t('discover.rowInProgressStep', {
            'a': '${progress.completedStepsCount}',
          }),
          mono: true,
        ),
      DiscoverProgressStatus.fresh => RewardChip.emerald(
          context,
          context.t('discover.points', {'n': '${item.rewardPoints}'}),
          mono: true,
        ),
    };

    return AppCard(
      radius: AppTheme.appCardRadius,
      padding: const EdgeInsets.all(13),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DiscoverDetailScreen(item: item),
        ),
      ),
      child: Row(
        children: [
          Hero(
            tag: 'discover-icon-${item.id}',
            child: AppIconBadge.fromDiscoverItem(item, size: 48, radius: 14),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.developer} · ${context.t(item.categoryKey)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 118),
            child: chip,
          ),
        ],
      ),
    );
  }
}
