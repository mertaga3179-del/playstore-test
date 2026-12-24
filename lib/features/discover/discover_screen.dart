import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/motion_widgets.dart';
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
            StaggeredEntrance(
              index: i,
              child: _DiscoverAppCard(
                item: items[i],
                progress: app.progressForDiscover(items[i].id),
              ),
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

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('discover.heroLabel'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: AnimatedCounterText(
                            value: done,
                            style: kMono.copyWith(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: c.textPrimary,
                              height: 1.05,
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            ' / $limit',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: kMono.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: c.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.borderSubtle, width: 1),
                ),
                child: AnimatedCounterText(
                  value: earnedToday,
                  prefix: '+',
                  suffix: ' ${context.t('common.pts')}',
                  style: kMono.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: earnedToday > 0 ? c.statusSuccess : c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SmoothProgressBar(
            progress: ratio,
            activeColor: c.accent,
            trackColor: c.surfaceTrack,
            height: 6,
          ),
          const SizedBox(height: 9),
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
                  color: c.textSecondary,
                ),
              ),
              Text(
                context.t('discover.heroCap', {'n': '$dailyCap'}),
                style: kMono.copyWith(
                  fontSize: 11.5,
                  color: c.textMuted,
                ),
              ),
            ],
          ),
        ],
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
