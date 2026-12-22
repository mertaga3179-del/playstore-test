import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/reports/qa_report_builder.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../apps/add_app_screen.dart';

/// Ayarlardan tamamen ayrılmış 14. Gün QA Raporları ekranı.
class QaReportsScreen extends StatefulWidget {
  const QaReportsScreen({super.key, this.initialListingId});

  final String? initialListingId;

  @override
  State<QaReportsScreen> createState() => _QaReportsScreenState();
}

class _QaReportsScreenState extends State<QaReportsScreen> {
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialListingId;
  }

  List<_ReportSource> _collectSources(BuildContext context) {
    final app = context.app;
    final out = <_ReportSource>[];
    final seen = <String>{};

    for (final l in app.myListings) {
      seen.add(l.id);
      final testers = app.testers[l.id] ?? const <Tester>[];
      final crashes =
          testers.where((t) => t.crashNote == CrashReport.crash).length;
      final freezes =
          testers.where((t) => t.crashNote == CrashReport.freeze).length;
      final notes = <QaFeedbackNote>[
        for (final t in testers)
          if (t.feedbackNote != null && t.feedbackNote!.trim().isNotEmpty)
            QaFeedbackNote(
              day: t.completedDays.clamp(1, 14),
              crash: t.crashNote,
              text: t.feedbackNote!.trim(),
            ),
      ];
      final completedCount = testers.where((t) => t.completedDays >= 14).length;
      out.add(
        _ReportSource(
          listing: l,
          data: QaReportData(
            appName: l.name,
            durationDays: 14,
            participantsCount: l.filledSlots,
            completedCount: completedCount,
            completedChecks: testers.isEmpty ? 0 : kCheckpoints.length,
            totalChecks: kCheckpoints.length,
            verificationMode: l.verificationMode,
            crashCount: crashes,
            freezeCount: freezes,
            notes: notes,
          ),
        ),
      );
    }

    for (final t in app.tests) {
      if (t.status == TestStatus.completed && !seen.contains(t.listing.id)) {
        seen.add(t.listing.id);
        out.add(
          _ReportSource(
            listing: t.listing,
            data: QaReportBuilder.fromActiveTest(t),
          ),
        );
      }
    }

    return out;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final sources = _collectSources(context);

    _ReportSource? selected;
    final wantedId = _selectedId ?? app.reportTestId;
    for (final s in sources) {
      if (s.listing.id == wantedId) {
        selected = s;
        break;
      }
    }
    selected ??= sources.isEmpty ? null : sources.first;

    final reportText = selected == null
        ? ''
        : QaReportBuilder.build(selected.data, app.lang);

    return Scaffold(
      appBar: AppBar(title: Text(context.t('qa.title'))),
      body: SafeArea(
        child: selected == null
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  EmptyStateView(
                    message: context.t('qa.empty'),
                    actionLabel: context.t('qa.addApp'),
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AddAppScreen(),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      children: [
                        if (sources.length > 1) ...[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final s in sources)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(s.listing.name),
                                      selected:
                                          s.listing.id == selected.listing.id,
                                      onSelected: (_) => setState(
                                        () => _selectedId = s.listing.id,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        // Seçili uygulama başlık kartı
                        AppCard(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              AppIconBadge.fromListing(
                                selected.listing,
                                size: 48,
                                radius: 13,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      selected.listing.name,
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
                                      selected.listing.developer,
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
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // 2x2 renkli özet kartları
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                label: context.t('qa.statParticipants'),
                                value: '${selected.data.participantsCount}',
                                color: c.accentBlueLight,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StatCard(
                                label: context.t('qa.statCompleted'),
                                value: '${selected.data.completedCount}',
                                color: c.accentGreen,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                label: context.t('qa.statIssues'),
                                value:
                                    '${selected.data.crashCount + selected.data.freezeCount}',
                                color: (selected.data.crashCount +
                                            selected.data.freezeCount) >
                                        0
                                    ? c.accentOrange
                                    : c.accentGreen,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StatCard(
                                label: context.t('qa.statFeedback'),
                                value: '${selected.data.notes.length}',
                                color: c.accentPurple,
                              ),
                            ),
                          ],
                        ),
                        SectionHeader(context.t('qa.previewTitle')),
                        AppCard(
                          padding: const EdgeInsets.all(14),
                          backgroundColor: c.surfaceElevated,
                          child: SelectableText(
                            reportText,
                            style: kMono.copyWith(
                              fontSize: 12.5,
                              height: 1.55,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    decoration: BoxDecoration(
                      color: c.scaffold,
                      border: Border(top: BorderSide(color: c.borderSubtle)),
                    ),
                    child: PrimaryActionButton(
                      icon: Icons.copy_rounded,
                      label: context.t('qa.copyBtn'),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final msg = context.t('common.copied');
                        await Clipboard.setData(ClipboardData(text: reportText));
                        messenger.showSnackBar(SnackBar(content: Text(msg)));
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ReportSource {
  const _ReportSource({required this.listing, required this.data});
  final Listing listing;
  final QaReportData data;
}

class _StatCard extends StatelessWidget {
  const _StatCard({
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
    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: color.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: kMono.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
