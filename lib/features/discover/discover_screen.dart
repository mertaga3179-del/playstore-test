import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../checkin/checkin_screen.dart';
import '../report/qa_reports_screen.dart';
import '../verification/verification_screen.dart';
import 'listing_detail_screen.dart';

enum _DiscoverFilter { all, openSpots, activeTests }

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  _DiscoverFilter _filter = _DiscoverFilter.all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _filter = _DiscoverFilter.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final q = _query.trim().toLowerCase();

    final joinedTests = app.tests
        .where((t) =>
            t.status == TestStatus.active || t.status == TestStatus.completed)
        .toList();
    final activeCount =
        joinedTests.where((t) => t.status == TestStatus.active).length;

    final items = app.pool.where((l) {
      if (_filter == _DiscoverFilter.openSpots && !l.hasFreeSlot) return false;
      if (_filter == _DiscoverFilter.activeTests && app.testFor(l.id) == null) {
        return false;
      }
      if (q.isEmpty) return true;
      return l.name.toLowerCase().contains(q) ||
          l.developer.toLowerCase().contains(q) ||
          context.t(l.categoryKey).toLowerCase().contains(q);
    }).toList();

    final filteredActiveTests = joinedTests.where((t) {
      if (q.isEmpty) return true;
      return t.listing.name.toLowerCase().contains(q) ||
          t.listing.developer.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(
          context.t('discover.subtitle'),
          style: TextStyle(fontSize: 13, color: c.textSecondary),
        ),
        const SizedBox(height: 12),
        // Modern koyu arama çubuğu
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.surfaceCard,
            prefixIcon: Icon(Icons.search_rounded, color: c.textSecondary),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    tooltip: context.t('discover.clearFilter'),
                    icon: Icon(Icons.close_rounded,
                        size: 18, color: c.textSecondary),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
            hintText: context.t('discover.search'),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.controlRadius),
              borderSide: BorderSide(color: c.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.controlRadius),
              borderSide: BorderSide(color: c.accentBlue, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // + Uygulamanı Listeye Ekle CTA kartı
        _AddAppCtaCard(onTap: app.requestAddListing),
        const SizedBox(height: 12),
        // Yatay kaydırılabilir sade filtre çipleri
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipPill(
                label: context.t('discover.all'),
                selected: _filter == _DiscoverFilter.all,
                onTap: () => setState(() => _filter = _DiscoverFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterChipPill(
                label: context.t('discover.openSlots'),
                selected: _filter == _DiscoverFilter.openSpots,
                onTap: () =>
                    setState(() => _filter = _DiscoverFilter.openSpots),
              ),
              const SizedBox(width: 8),
              _FilterChipPill(
                label: context.t('discover.activeFilter'),
                badgeCount: activeCount,
                selected: _filter == _DiscoverFilter.activeTests,
                onTap: () =>
                    setState(() => _filter = _DiscoverFilter.activeTests),
              ),
            ],
          ),
        ),
        // Aktif Testlerim kompakt şeridi
        if (_filter == _DiscoverFilter.activeTests) ...[
          SectionHeader(context.t('discover.activeHeader')),
          if (filteredActiveTests.isEmpty)
            EmptyStateView(
              message: context.t('discover.activeEmpty'),
              actionLabel: context.t('discover.exploreBtn'),
              onAction: _clearFilters,
            )
          else
            for (final t in filteredActiveTests)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ActiveTestCompactCard(test: t),
              ),
        ] else ...[
          if (_filter == _DiscoverFilter.all &&
              filteredActiveTests.isNotEmpty) ...[
            SectionHeader(context.t('discover.activeHeader')),
            for (final t in filteredActiveTests)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ActiveTestCompactCard(test: t),
              ),
          ],
          SectionHeader(
            context.t('discover.count', {'n': '${items.length}'}),
          ),
          if (app.isLoading)
            const LoadingView()
          else if (app.loadErrorKey != null)
            ErrorRetryView(
              message: context.t(app.loadErrorKey!),
              onRetry: app.refreshData,
            )
          else if (items.isEmpty)
            EmptyStateView(
              message: context.t('discover.empty'),
              actionLabel: context.t('discover.clearFilter'),
              onAction: _clearFilters,
            )
          else
            for (final l in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ListingCard(listing: l),
              ),
        ],
      ],
    );
  }
}

class _AddAppCtaCard extends StatelessWidget {
  const _AddAppCtaCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: c.accentBlue.withValues(alpha: 0.45),
      backgroundColor: c.accentBlue.withValues(alpha: 0.08),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.accentBlue.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.accentBlue.withValues(alpha: 0.4)),
            ),
            child: Icon(Icons.add_rounded, color: c.accentBlueLight, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('discover.addCtaTitle'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.t('discover.addCtaSub'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: c.accentBlueLight, size: 22),
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(999);
    return Material(
      color: selected ? c.accentBlue : c.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: selected ? c.accentBlue : c.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : c.textSecondary,
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : c.accentBlue.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: kMono.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : c.accentBlueLight,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveTestCompactCard extends StatelessWidget {
  const _ActiveTestCompactCard({required this.test});
  final ActiveTest test;

  void _openTest(BuildContext context) {
    if (test.status == TestStatus.completed) {
      context.app.openReport(test.id);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QaReportsScreen(initialListingId: test.id),
        ),
      );
      return;
    }
    final next = test.nextCheckpoint;
    if (next == null) return;
    final state = test.stateOf(next);
    if (state == CheckpointState.open || state == CheckpointState.delayed) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => next == kCheckpoints.first
              ? VerificationScreen(test: test)
              : CheckinScreen(test: test, checkpoint: next),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListingDetailScreen(listing: test.listing),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final next = test.nextCheckpoint;
    final nextState = next == null ? null : test.stateOf(next);

    final (String statusText, Color statusColor) =
        switch (test.status) {
      TestStatus.completed => (
          context.t('discover.stateCompleted'),
          c.accentGreen,
        ),
      _ when nextState == CheckpointState.delayed => (
          context.t('discover.stateDelayed'),
          c.accentOrange,
        ),
      _ when nextState == CheckpointState.open => (
          context.t('discover.stateOpen'),
          c.accentBlueLight,
        ),
      _ => (
          context.t('discover.stateVerified'),
          c.accentGreen,
        ),
    };

    final clampedDay = test.day.clamp(1, 14);
    final progress = (clampedDay / 14).clamp(0.05, 1.0);

    return AppCard(
      onTap: () => _openTest(context),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          AppIconBadge.fromListing(test.listing, size: 46, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        test.listing.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(statusText, color: statusColor),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 5,
                          backgroundColor: c.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      context.t('discover.dayProgress', {
                        'a': '$clampedDay',
                        'b': '14',
                      }),
                      style: kMono.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final spotsLeft = (listing.totalSlots - listing.filledSlots).clamp(0, 999);
    final joined = context.app.testFor(listing.id) != null;

    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ListingDetailScreen(listing: listing),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          AppIconBadge.fromListing(listing, size: 52, radius: 14),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${listing.developer} · ${context.t(listing.categoryKey)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                if (joined || !listing.hasFreeSlot || spotsLeft <= 6) ...[
                  const SizedBox(height: 6),
                  StatusPill(
                    joined
                        ? context.t('discover.joined')
                        : listing.hasFreeSlot
                            ? context.t('discover.spotsLeft', {'n': '$spotsLeft'})
                            : context.t('discover.spotFull'),
                    color: joined
                        ? c.accentGreen
                        : listing.hasFreeSlot
                            ? c.accentBlueLight
                            : c.accentRed,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: c.amberFill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: c.accentAmber.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.stars_rounded, size: 14, color: c.accentAmber),
                    const SizedBox(width: 4),
                    Text(
                      context.t('discover.points', {'n': '${listing.reward}'}),
                      style: kMono.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: c.accentAmber,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Icon(Icons.chevron_right_rounded, color: c.textMuted, size: 20),
            ],
          ),
        ],
      ),
    );
  }
}
