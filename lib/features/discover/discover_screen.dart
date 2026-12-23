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

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final q = _query.trim().toLowerCase();
    final todayDone = app.discoverCompletedTodayCount;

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
      padding: const EdgeInsets.only(top: 12, bottom: 32),
      children: [
        // İnce tek satır arama alanı
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchCtrl,
            textInputAction: TextInputAction.search,
            autocorrect: false,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              filled: true,
              fillColor: c.surfaceElevated,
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
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Günlük ilerleme satırı (Bugün 0/5 tamamlandı)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            context.t('discover.dailyProgress', {
              'a': '$todayDone',
              'b': '${AppEconomy.discoverDailyLimit}',
            }),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: kMono.copyWith(
              fontSize: 12.5,
              color: todayDone >= AppEconomy.discoverDailyLimit
                  ? c.statusWarn
                  : c.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Sakin yatay filtre satırı (alt çizgili / hafif dolgulu)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _QuietFilterTab(
                label: context.t('discover.all'),
                selected: _filter == _DiscoverTabFilter.all,
                onTap: () => setState(() => _filter = _DiscoverTabFilter.all),
              ),
              const SizedBox(width: 8),
              _QuietFilterTab(
                label: context.t('discover.filterFresh'),
                selected: _filter == _DiscoverTabFilter.fresh,
                onTap: () => setState(() => _filter = _DiscoverTabFilter.fresh),
              ),
              const SizedBox(width: 8),
              _QuietFilterTab(
                label: context.t('discover.filterInProgress'),
                selected: _filter == _DiscoverTabFilter.inProgress,
                onTap: () =>
                    setState(() => _filter = _DiscoverTabFilter.inProgress),
              ),
              const SizedBox(width: 8),
              _QuietFilterTab(
                label: context.t('discover.filterCompleted'),
                selected: _filter == _DiscoverTabFilter.completed,
                onTap: () =>
                    setState(() => _filter = _DiscoverTabFilter.completed),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const HairlineDivider(),
        if (app.isLoading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: LoadingView(),
          )
        else if (app.loadErrorKey != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: ErrorRetryView(
              message: context.t(app.loadErrorKey!),
              onRetry: app.refreshData,
            ),
          )
        else if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: EmptyStateView(
              message: context.t('discover.empty'),
              actionLabel: context.t('discover.clearFilter'),
              onAction: _clearFilters,
            ),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            _DiscoverAppRow(
              item: items[i],
              status: app.progressForDiscover(items[i].id).status,
            ),
            if (i < items.length - 1)
              const HairlineDivider(indent: 78, endIndent: 16),
          ],
        const HairlineDivider(),
        ListRow(
          onTap: () => app.requestAddListing(forDiscover: true),
          leading: Icon(Icons.add_rounded, size: 22, color: c.accent),
          title: context.t('discover.addOwnLink'),
          trailing: Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: c.textMuted,
          ),
        ),
      ],
    );
  }
}

class _QuietFilterTab extends StatelessWidget {
  const _QuietFilterTab({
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? c.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? c.textPrimary : c.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DiscoverAppRow extends StatelessWidget {
  const _DiscoverAppRow({
    required this.item,
    required this.status,
  });

  final DiscoverItem item;
  final DiscoverProgressStatus status;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    final Widget trailing = switch (status) {
      DiscoverProgressStatus.completed => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_rounded, size: 16, color: c.accent),
            const SizedBox(width: 4),
            Text(
              context.t('discover.rowCompleted'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.accent,
              ),
            ),
          ],
        ),
      DiscoverProgressStatus.inProgress => Text(
          context.t('discover.rowInProgress'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: c.statusWarn,
          ),
        ),
      DiscoverProgressStatus.fresh => Text(
          '+${item.rewardPoints}',
          style: kMono.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: c.accent,
          ),
        ),
    };

    return ListRow(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DiscoverDetailScreen(item: item),
        ),
      ),
      leading: AppIconBadge.fromDiscoverItem(item, size: 48, radius: 12),
      title: item.name,
      subtitle: '${item.developer} · ${context.t(item.categoryKey)}',
      trailing: trailing,
    );
  }
}
