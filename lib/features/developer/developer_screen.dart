import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../moderation/report_dialog.dart';

/// Ekran 6 — Geliştirici paneli.
class DeveloperScreen extends StatefulWidget {
  const DeveloperScreen({super.key});

  @override
  State<DeveloperScreen> createState() => _DeveloperScreenState();
}

class _DeveloperScreenState extends State<DeveloperScreen> {
  String? _selectedId;

  final _name = TextEditingController();
  final _group = TextEditingController();
  final _play = TextEditingController();
  final _desc = TextEditingController();
  final _reward = TextEditingController(text: '100');
  final _size = TextEditingController(text: '10');
  int _slots = AppConfig.maxSlotTarget;
  VerificationMode _mode = VerificationMode.screenshotOcr;
  String? _formError;

  @override
  void dispose() {
    for (final c in [_name, _group, _play, _desc, _reward, _size]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final app = context.app;
    final name = _name.text.trim();
    final group = _group.text.trim();
    final play = _play.text.trim();
    final reward = int.tryParse(_reward.text.trim());
    final size = double.tryParse(_size.text.trim().replaceAll(',', '.'));
    String? err;
    if (!app.canOpenListing) {
      err = context.t('dev.errTrust');
    } else if (name.length < 2) {
      err = context.t('dev.errName');
    } else if (!group.startsWith('https://') || !play.startsWith('https://')) {
      err = context.t('dev.errLinks');
    } else if (reward == null || reward < 20 || reward > 300) {
      err = context.t('dev.errReward');
    } else if (size == null || size <= 0) {
      err = context.t('dev.errSize');
    }
    if (err != null) {
      setState(() => _formError = err);
      return;
    }
    final desc = _desc.text.trim().isEmpty ? name : _desc.text.trim();
    final listing = Listing(
      id: 'own-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      developer: context.t('dev.me'),
      description: {'tr': desc, 'en': desc},
      categoryKey: 'cat.tools',
      reward: reward!,
      verificationMode: _mode,
      filledSlots: 0,
      totalSlots: _slots,
      sizeMb: size!,
      groupUrl: group,
      playUrl: play,
      isOwn: true,
    );
    final msg = context.t('dev.added');
    final messenger = ScaffoldMessenger.of(context);
    await app.addMyListing(listing);
    if (!mounted) return;
    setState(() {
      _formError = null;
      _selectedId = listing.id;
      _name.clear();
      _group.clear();
      _play.clear();
      _desc.clear();
    });
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final mine = app.myListings;
    Listing? selected;
    for (final l in mine) {
      if (l.id == _selectedId) selected = l;
    }
    selected ??= mine.isEmpty ? null : mine.first;
    final testers = selected == null ? <Tester>[] : (app.testers[selected.id] ?? []);
    int count(TesterStatus s) => testers.where((t) => t.status == s).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (app.listingPaused)
          NoticeStrip(
            error: true,
            title: context.t('dev.pausedTitle'),
            text: context.t('dev.pausedText'),
          ),
        if (selected == null)
          Panel(child: Text(context.t('dev.noListing')))
        else ...[
          SectionTitle(context.t('dev.myListings')),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final l in mine)
                ChoiceChip(
                  label: Text(l.name),
                  selected: l.id == selected.id,
                  onSelected: (_) => setState(() => _selectedId = l.id),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Panel(
            child: Column(
              children: [
                KeyValueRow(context.t('detail.slots'),
                    context.t('discover.slots', {
                      'a': '${selected.filledSlots}',
                      'b': '${selected.totalSlots}',
                    }),
                    mono: true),
                KeyValueRow(context.t('detail.verification'),
                    context.modeLabel(selected.verificationMode)),
                KeyValueRow(context.t('detail.reward'),
                    context.t('discover.points', {'n': '${selected.reward}'}),
                    mono: true),
              ],
            ),
          ),
          SectionTitle(context.t('dev.summary')),
          Row(
            children: [
              _stat(context, context.t('tester.active'),
                  count(TesterStatus.active), StatusColors.ok(context)),
              const SizedBox(width: 8),
              _stat(context, context.t('tester.delayed'),
                  count(TesterStatus.delayed), StatusColors.warn(context)),
              const SizedBox(width: 8),
              _stat(context, context.t('tester.eliminated'),
                  count(TesterStatus.eliminated),
                  Theme.of(context).colorScheme.error),
            ],
          ),
          SectionTitle(context.t('dev.testers')),
          Text(context.t('dev.anon'),
              style: TextStyle(
                  fontSize: 13, color: Theme.of(context).colorScheme.secondary)),
          const SizedBox(height: 8),
          if (testers.isEmpty)
            Panel(child: Text(context.t('dev.noTesters')))
          else ...[
            for (final t in [
              ...testers.where((x) => x.flagged),
              ...testers.where((x) => !x.flagged),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _testerRow(context, selected.id, t),
              ),
          ],
        ],
        SectionTitle(context.t('dev.addTitle')),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_formError != null) NoticeStrip(text: _formError!, error: true),
              TextField(
                controller: _name,
                decoration: InputDecoration(labelText: context.t('dev.fName')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _desc,
                decoration: InputDecoration(labelText: context.t('dev.fDesc')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _group,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: context.t('detail.groupLink'),
                  hintText: 'https://groups.google.com/g/...',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _play,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: context.t('detail.playLink'),
                  hintText: 'https://play.google.com/apps/testing/...',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _reward,
                      keyboardType: TextInputType.number,
                      decoration:
                          InputDecoration(labelText: context.t('dev.fReward')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _size,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          InputDecoration(labelText: context.t('dev.fSize')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(context.t('dev.fSlots'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (var n = AppConfig.minSlotTarget;
                      n <= AppConfig.maxSlotTarget;
                      n++)
                    ButtonSegment(value: n, label: Text('$n')),
                ],
                selected: {_slots},
                onSelectionChanged: (s) => setState(() => _slots = s.first),
              ),
              const SizedBox(height: 16),
              Text(context.t('detail.verification'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<VerificationMode>(
                showSelectedIcon: false,
                segments: [
                  for (final m in VerificationMode.values)
                    ButtonSegment(value: m, label: Text(context.modeLabel(m))),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: Text(context.t('dev.add')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(BuildContext context, String label, int n, Color color) {
    return Expanded(
      child: Panel(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Text('$n',
                style: kMono.copyWith(
                    fontSize: 24, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.secondary)),
          ],
        ),
      ),
    );
  }

  Widget _testerRow(BuildContext context, String listingId, Tester t) {
    final cs = Theme.of(context).colorScheme;
    final color = switch (t.status) {
      TesterStatus.active => StatusColors.ok(context),
      TesterStatus.delayed => StatusColors.warn(context),
      TesterStatus.eliminated => cs.error,
    };
    return Panel(
      padding: const EdgeInsets.all(12),
      borderColor: t.flagged ? StatusColors.warn(context) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(t.id,
                    style: kMono.copyWith(fontWeight: FontWeight.w800)),
              ),
              if (t.verificationDecision == VerificationDecision.suspicious)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Tag(
                    context.t('verify.decision.suspicious'),
                    color: StatusColors.warn(context),
                  ),
                ),
              Tag(context.t('tester.${t.status.name}'), color: color),
              IconButton(
                tooltip: context.t('moderation.action'),
                icon: const Icon(Icons.flag_outlined, size: 18),
                onPressed: () => showContentReportDialog(
                  context,
                  targetType: ReportTargetType.feedback,
                  targetId: '$listingId:${t.id}',
                  targetLabel: '${t.id} · ${context.t('moderation.feedbackTarget')}',
                ),
              ),
            ],
          ),
          if (t.escrowSession != null) ...[
            const SizedBox(height: 6),
            Text(
              '${context.t('active.earned')}: ${t.escrowSession!.released} · '
              '${context.t('wallet.locked')}: ${t.escrowSession!.lockedRemaining}'
              '${t.dHash != null ? ' · dHash ${t.dHash!.substring(0, 8)}…' : ''}',
              style: kMono.copyWith(fontSize: 11, color: cs.secondary),
            ),
          ],
          if (t.flagged) ...[
            const SizedBox(height: 8),
            Text(
              '${context.t('dev.suspicious')}: ${context.t(t.flagReasonKey ?? 'flag.fast')}',
              style: TextStyle(color: StatusColors.warn(context)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final msg = context.t('dev.approvedMsg', {'id': t.id});
                      await context.app
                          .resolveTester(listingId, t, approve: true);
                      messenger.showSnackBar(SnackBar(content: Text(msg)));
                    },
                    child: Text(context.t('dev.approve')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final msg = context.t('dev.objectedMsg', {'id': t.id});
                      await context.app
                          .resolveTester(listingId, t, approve: false);
                      messenger.showSnackBar(SnackBar(content: Text(msg)));
                    },
                    child: Text(context.t('dev.object')),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
