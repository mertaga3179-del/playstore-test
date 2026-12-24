import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../models/models.dart';
import '../apps/add_app_screen.dart';
import '../apps/play_console_guide_screen.dart';

/// Gruba Katıl ekranı — uygulama seçimi, dinamik bakiye özeti ve 5 zorunlu dokunsal taahhüt.
class GroupJoinScreen extends StatefulWidget {
  const GroupJoinScreen({super.key, required this.group});

  final BetaGroup group;

  @override
  State<GroupJoinScreen> createState() => _GroupJoinScreenState();
}

class _GroupJoinScreenState extends State<GroupJoinScreen> {
  String? _selectedListingId;
  final List<bool> _checks = List<bool>.filled(5, false);
  bool _submitting = false;

  void _toggleCheck(int index) {
    HapticFeedback.selectionClick();
    setState(() => _checks[index] = !_checks[index]);
  }

  List<Listing> _eligibleApps(List<Listing> mine) {
    final closed =
        mine.where((l) => l.publishMode == ListingPublishMode.group).toList();
    return closed.isNotEmpty ? closed : mine;
  }

  Future<void> _addApp() async {
    final created = await Navigator.of(context).push<Listing>(
      MaterialPageRoute<Listing>(
        builder: (_) =>
            const AddAppScreen(initialMode: ListingPublishMode.group),
      ),
    );
    if (created != null && mounted) {
      setState(() => _selectedListingId = created.id);
    }
  }

  Future<void> _submit(Listing selectedApp) async {
    setState(() => _submitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final okMsg = context.t('groups.joinedToast');
    final lowMsg = context.t('groups.insufficientBalance');
    final restrictedMsg = context.t('groups.restrictedReason');
    final res = await context.app.joinGroupWithDeposit(
      widget.group,
      selectedApp,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (res == GroupJoinResult.joined) {
      await HapticFeedback.lightImpact();
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(okMsg)));
      Navigator.of(context).pop(true);
    } else if (res == GroupJoinResult.reputationRestricted) {
      messenger.showSnackBar(SnackBar(content: Text(restrictedMsg)));
    } else if (res == GroupJoinResult.insufficientPoints) {
      messenger.showSnackBar(SnackBar(content: Text(lowMsg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final terms = app.groupEntryTerms;
    final apps = _eligibleApps(app.myListings);

    Listing? selectedApp;
    for (final l in apps) {
      if (l.id == _selectedListingId) {
        selectedApp = l;
        break;
      }
    }
    selectedApp ??= apps.isNotEmpty ? apps.first : null;

    final hasEnoughBalance =
        terms.canJoin && app.wallet.available >= terms.entryPoints;
    final allChecked = _checks.every((v) => v);
    final canConfirm = !_submitting &&
        selectedApp != null &&
        terms.canJoin &&
        hasEnoughBalance &&
        allChecked;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${context.t('join.title')} · ${widget.group.codeLabel(app.lang)}',
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              children: [
                // 1) Alacağın / Vereceğin özet kartı
                AppCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ExchangeRow(
                        label: context.t('join.getLabel'),
                        body: context.t('join.getBody'),
                        dotColor: c.statusSuccess,
                      ),
                      const SizedBox(height: 10),
                      _ExchangeRow(
                        label: context.t('join.giveLabel'),
                        body: context.t('join.giveBody', {
                          'entry': '${terms.entryPoints}',
                        }),
                        dotColor: c.accent,
                      ),
                    ],
                  ),
                ),

                // 2) Uygulamanı Seç
                SectionHeader(context.t('join.selectAppTitle')),
                if (apps.isEmpty)
                  AppCard(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.t('join.noAppTitle'),
                          style: TextStyle(
                            fontSize: 13.5,
                            color: c.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(context.t('join.addAppBtn')),
                          onPressed: _addApp,
                        ),
                      ],
                    ),
                  )
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < apps.length; i++) ...[
                          _AppSelectRow(
                            listing: apps[i],
                            selected: selectedApp?.id == apps[i].id,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedListingId = apps[i].id);
                            },
                          ),
                          if (i < apps.length - 1)
                            const HairlineDivider(indent: 14, endIndent: 14),
                        ],
                      ],
                    ),
                  ),

                // 3) Bakiye Özeti
                SectionHeader(context.t('join.balanceTitle')),
                AppCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.t('join.currentPoints'),
                              style: TextStyle(
                                fontSize: 13.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            '${app.wallet.available} ${context.t('common.pts')}',
                            style: kMono.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.t('join.entryFeeLabel'),
                              style: TextStyle(
                                fontSize: 13.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            terms.canJoin
                                ? '${terms.entryPoints} ${context.t('common.pts')}'
                                : context.t('rules.restrictedCell'),
                            style: kMono.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: terms.canJoin
                                  ? (hasEnoughBalance
                                      ? c.accent
                                      : c.statusError)
                                  : c.statusError,
                            ),
                          ),
                        ],
                      ),
                      if (!terms.canJoin) ...[
                        const SizedBox(height: 10),
                        Text(
                          context.t('groups.restrictedReason'),
                          style:
                              TextStyle(fontSize: 12.5, color: c.statusError),
                        ),
                      ] else if (!hasEnoughBalance) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.t('join.lowBalanceMsg', {
                                  'need': '${terms.entryPoints}',
                                  'have': '${app.wallet.available}',
                                }),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: c.statusWarn,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context)
                                    .popUntil((route) => route.isFirst);
                                app.goTab(0);
                              },
                              child: Text(context.t('groups.goDiscover')),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // 4) 5 Zorunlu Onay — sade Divider ayırıcılı satırlar + sakin tik animasyonu
                SectionHeader(context.t('join.commitTitle')),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _CommitmentRow(
                        checked: _checks[0],
                        title: context.t('join.c1Title'),
                        onTap: () => _toggleCheck(0),
                        extraAction: Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(48, 40),
                              tapTargetSize: MaterialTapTargetSize.padded,
                              alignment: Alignment.centerLeft,
                            ),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const PlayConsoleGuideScreen(),
                              ),
                            ),
                            child: Text(context.t('apps.guideActionShort')),
                          ),
                        ),
                      ),
                      const HairlineDivider(indent: 16, endIndent: 16),
                      _CommitmentRow(
                        checked: _checks[1],
                        title: context.t('join.c2Title'),
                        subtitle: context.t('join.c2Sub'),
                        onTap: () => _toggleCheck(1),
                      ),
                      const HairlineDivider(indent: 16, endIndent: 16),
                      _CommitmentRow(
                        checked: _checks[2],
                        title: context.t('join.c3Title'),
                        onTap: () => _toggleCheck(2),
                      ),
                      const HairlineDivider(indent: 16, endIndent: 16),
                      _CommitmentRow(
                        checked: _checks[3],
                        title: context.t('join.c4Title'),
                        subtitle: context.t('join.c4Sub'),
                        onTap: () => _toggleCheck(3),
                      ),
                      const HairlineDivider(indent: 16, endIndent: 16),
                      _CommitmentRow(
                        checked: _checks[4],
                        title: context.t('join.c5Title'),
                        onTap: () => _toggleCheck(4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Opak sabit alt bar: Vazgeç | Gruba Katıl
          Container(
            decoration: BoxDecoration(
              color: c.surfaceOpaque,
              border: Border(top: BorderSide(color: c.borderSubtle, width: 1)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.t('join.footerSummary', {
                        'refund': '${terms.refundPoints}',
                        'entry': '${terms.entryPoints}',
                      }),
                      style: kMono.copyWith(
                        fontSize: 12,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: () => Navigator.of(context).pop(false),
                            child: Text(context.t('join.cancelBtn')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed:
                                canConfirm ? () => _submit(selectedApp!) : null,
                            child: Text(context.t('join.confirmBtn')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExchangeRow extends StatelessWidget {
  const _ExchangeRow({
    required this.label,
    required this.body,
    required this.dotColor,
  });

  final String label;
  final String body;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: c.textSecondary,
              ),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                TextSpan(text: body),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AppSelectRow extends StatelessWidget {
  const _AppSelectRow({
    required this.listing,
    required this.selected,
    required this.onTap,
  });

  final Listing listing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ListRow(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      leading: AppIconBadge.fromListing(listing, size: 42, radius: 11),
      title: listing.name,
      subtitle: context.t(listing.categoryKey),
      trailing: Icon(
        selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        size: 22,
        color: selected ? c.statusSuccess : c.textMuted,
      ),
    );
  }
}

class _CommitmentRow extends StatelessWidget {
  const _CommitmentRow({
    required this.checked,
    required this.title,
    this.subtitle,
    this.extraAction,
    required this.onTap,
  });

  final bool checked;
  final String title;
  final String? subtitle;
  final Widget? extraAction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: checked ? c.statusSuccess : c.surfaceElevated,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: checked ? c.statusSuccess : c.borderStrong,
                      width: 1.4,
                    ),
                  ),
                  child: AnimatedCheckMark(
                    checked: checked,
                    color: c.onAccent,
                    size: 14,
                    strokeWidth: 2.2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        height: 1.38,
                        color: c.textPrimary,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                    ?extraAction,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
