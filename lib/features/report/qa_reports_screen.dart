import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/reports/qa_report_builder.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../apps/add_app_screen.dart';

/// Prototip tasarımına uygun 14. Gün QA Raporları ekranı.
/// KPI başlıkları kesilmez ("Çökme") ve rapor metni 14 günlük günlük modeli yansıtır.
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
      final participants = testers.isNotEmpty ? testers.length : l.filledSlots;
      final completedCount = testers.where((t) => t.completedDays >= 14).length;
      final activeOrDone = testers
          .where((t) => t.status != TesterStatus.eliminated)
          .toList();
      final completedChecks = activeOrDone.isEmpty
          ? 0
          : kCheckpoints
              .where((cp) => activeOrDone.every((t) => t.completedDays >= cp))
              .length;
      out.add(
        _ReportSource(
          listing: l,
          data: QaReportData(
            appName: l.name,
            durationDays: 14,
            participantsCount: participants,
            completedCount: completedCount,
            completedChecks: completedChecks,
            totalChecks: kCheckpoints.length,
            verificationMode: l.verificationMode,
            crashCount: crashes,
            freezeCount: freezes,
            notes: notes,
            currentDay: l.groupDay < 14 ? l.groupDay : null,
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
      body: selected == null
          ? SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(18),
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
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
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

                      // Uygulama başlık kartı
                      AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            AppIconBadge.fromListing(
                              selected.listing,
                              size: 48,
                              radius: 14,
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selected.listing.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    app.developerDisplayFor(selected.listing),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                  if (!AppConfig.isSupabaseConfigured) ...[
                                    const SizedBox(height: 6),
                                    RewardChip.amber(
                                      context,
                                      context.t('common.sampleDemoData'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 4 KPI kutusu (Katılımcı · Tamamlayan · Çökme · Not)
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              label: context.t('qa.statParticipants'),
                              value: '${selected.data.participantsCount}',
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: _StatTile(
                              label: context.t('qa.statCompleted'),
                              value: '${selected.data.completedCount}',
                              valueColor: c.statusSuccess,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: _StatTile(
                              label: context.t('qa.statIssues'),
                              value:
                                  '${selected.data.crashCount + selected.data.freezeCount}',
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: _StatTile(
                              label: context.t('qa.statFeedback'),
                              value: '${selected.data.notes.length}',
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
                            color: c.textBody,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Opak sabit alt bar + zümrüt kopyala butonu
                Container(
                  decoration: BoxDecoration(
                    color: c.surfaceOpaque,
                    border: Border(
                      top: BorderSide(color: c.borderSubtle, width: 1),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                      child: ActionButton(
                        icon: Icons.copy_rounded,
                        emerald: true,
                        label: context.t('qa.copyBtn'),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final msg = context.t('common.copied');
                          await Clipboard.setData(
                            ClipboardData(text: reportText),
                          );
                          if (!context.mounted) return;
                          HapticFeedback.lightImpact();
                          messenger.showSnackBar(SnackBar(content: Text(msg)));
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ReportSource {
  const _ReportSource({required this.listing, required this.data});
  final Listing listing;
  final QaReportData data;
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppCard(
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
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
                color: valueColor ?? c.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(fontSize: 11, color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
