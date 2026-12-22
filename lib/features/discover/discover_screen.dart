import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import 'listing_detail_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  String _query = '';
  VerificationMode? _mode;
  bool _onlyOpen = false;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final q = _query.trim().toLowerCase();
    final items = app.pool.where((l) {
      if (_mode != null && l.verificationMode != _mode) return false;
      if (_onlyOpen && !l.hasFreeSlot) return false;
      if (q.isEmpty) return true;
      return l.name.toLowerCase().contains(q) ||
          l.developer.toLowerCase().contains(q) ||
          context.t(l.categoryKey).toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const WalletBar(),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: context.t('discover.search'),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            ChoiceChip(
              label: Text(context.t('discover.all')),
              selected: _mode == null,
              onSelected: (_) => setState(() => _mode = null),
            ),
            for (final m in VerificationMode.values)
              ChoiceChip(
                label: Text(context.modeLabel(m)),
                selected: _mode == m,
                onSelected: (_) => setState(() => _mode = m),
              ),
            FilterChip(
              label: Text(context.t('discover.openSlots')),
              selected: _onlyOpen,
              onSelected: (v) => setState(() => _onlyOpen = v),
            ),
          ],
        ),
        SectionTitle(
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
          EmptyStateView(message: context.t('discover.empty'))
        else
          for (final l in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ListingCard(listing: l),
            ),
      ],
    );
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final joined = context.app.testFor(listing.id) != null;
    return Panel(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ListingDetailScreen(listing: listing),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  listing.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Text(
                context.t('discover.points', {'n': '${listing.reward}'}),
                style: kMono.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${listing.developer} · ${context.t(listing.categoryKey)}',
            style: TextStyle(color: cs.secondary, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Tag(context.modeLabel(listing.verificationMode)),
              Tag(
                context.t('discover.slots', {
                  'a': '${listing.filledSlots}',
                  'b': '${listing.totalSlots}',
                }),
                mono: true,
                color: listing.hasFreeSlot ? null : cs.error,
              ),
              Tag('${listing.sizeMb.toStringAsFixed(1)} MB', mono: true),
              if (joined)
                Tag(context.t('discover.joined'), color: StatusColors.ok(context)),
            ],
          ),
        ],
      ),
    );
  }
}
