import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../models/models.dart';

/// 2 Yayın Seçenekli Yeni Uygulama Ekle ekranı: Yayında (Keşfet · 25/hak) veya Kapalı Beta (Gruplar · 150).
class AddAppScreen extends StatefulWidget {
  const AddAppScreen({super.key, this.initialMode});

  final ListingPublishMode? initialMode;

  @override
  State<AddAppScreen> createState() => _AddAppScreenState();
}

class _AddAppScreenState extends State<AddAppScreen> {
  final _nameCtrl = TextEditingController();
  final _devCtrl = TextEditingController();
  final _playLinkCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  ListingPublishMode _mode = ListingPublishMode.discover;
  int _discoverSlots = AppEconomy.discoverDefaultSlots;
  int _iconIndex = 0;
  int _colorIndex = 0;
  String _categoryKey = 'cat.tools';
  String? _error;
  bool _saving = false;
  bool _initialized = false;

  static const List<int> _slotPackages = [1, 4, 10];
  static const List<String> _categories = [
    'cat.finance',
    'cat.health',
    'cat.games',
    'cat.tools',
    'cat.productivity',
    'cat.education',
    'cat.other',
  ];

  int _totalCostFor(GroupEntryTerms terms) =>
      _mode == ListingPublishMode.discover
          ? _discoverSlots * AppEconomy.discoverSlotCost
          : (terms.canJoin ? terms.entryPoints : AppEconomy.groupEntryTotalPoints);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final app = context.app;
      _mode = widget.initialMode ??
          (app.preferDiscoverAddMode
              ? ListingPublishMode.discover
              : ListingPublishMode.group);
      final name = app.currentUser?.displayName.trim() ?? '';
      if (name.isNotEmpty && _devCtrl.text.isEmpty) {
        _devCtrl.text = name;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _devCtrl.dispose();
    _playLinkCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  static final RegExp _pkgPattern =
      RegExp(r'^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z0-9_]+)+$');

  static bool _isValidPlayStoreUrl(String url, {required bool isDiscover}) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host != 'play.google.com') {
      return false;
    }
    String? pkg;
    if (uri.path == '/store/apps/details') {
      pkg = uri.queryParameters['id']?.trim();
    } else if (!isDiscover && uri.path.startsWith('/apps/testing/')) {
      pkg = uri.path.substring('/apps/testing/'.length).split('/').first.trim();
    }
    if (pkg == null || !_pkgPattern.hasMatch(pkg)) return false;
    if (pkg.toLowerCase().startsWith('com.example.')) return false;
    return true;
  }

  Future<void> _submit() async {
    final app = context.app;
    final name = _nameCtrl.text.trim();
    final dev = _devCtrl.text.trim();
    final link = _playLinkCtrl.text.trim();
    final note = _noteCtrl.text.trim();
    final cost = _totalCostFor(app.groupEntryTerms);
    final isDiscover = _mode == ListingPublishMode.discover;

    String? err;
    if (app.wallet.available < cost) {
      err = context.t('addApp.errBalance', {
        'need': '$cost',
        'have': '${app.wallet.available}',
      });
    } else if (name.length < 2) {
      err = context.t('addApp.errName');
    } else if (dev.length < 2) {
      err = context.t('addApp.errDev');
    } else if (AppConfig.isSupabaseConfigured && link.isEmpty) {
      err = context.t('addApp.errPlayLinkRequired');
    } else if (link.isNotEmpty &&
        !_isValidPlayStoreUrl(link, isDiscover: isDiscover)) {
      err = context.t('addApp.errPlayLinkRequired');
    }

    if (err != null) {
      setState(() => _error = err);
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });

    final slug = name
        .toLowerCase()
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');

    final listing = Listing(
      id: 'own-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      developer: dev,
      description: {
        'tr': note.isEmpty
            ? '$name kullanıcı geri bildirimi ve test kaydı.'
            : note,
        'en': note.isEmpty ? '$name user feedback and testing entry.' : note,
      },
      categoryKey: _categoryKey,
      reward: isDiscover
          ? AppEconomy.discoverRewardPoints
          : AppEconomy.groupEntryTotalPoints,
      verificationMode: VerificationMode.screenshotOcr,
      filledSlots: 0,
      totalSlots: isDiscover ? _discoverSlots : AppEconomy.groupTotalSeats,
      sizeMb: 12.0,
      groupUrl:
          'https://groups.google.com/g/${slug.isEmpty ? 'betakilit' : slug}-beta',
      playUrl: link,
      isOwn: true,
      iconIndex: _iconIndex,
      colorIndex: _colorIndex,
      publishMode: _mode,
      groupDay: 1,
    );

    final messenger = ScaffoldMessenger.of(context);
    final okMsg = context.t('addApp.added');
    final navigator = Navigator.of(context);
    final ok = await app.publishApp(listing: listing, costPoints: cost);
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _saving = false;
        _error = context.t('addApp.errBalance', {
          'need': '$cost',
          'have': '${app.wallet.available}',
        });
      });
      return;
    }
    await HapticFeedback.lightImpact();
    if (!mounted) return;
    navigator.pop(listing);
    messenger.showSnackBar(SnackBar(content: Text(okMsg)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final terms = app.groupEntryTerms;
    final cost = _totalCostFor(terms);
    final hasEnough = app.wallet.available >= cost;

    return Scaffold(
      appBar: AppBar(title: Text(context.t('addApp.title'))),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  if (_error != null) ...[
                    Text(
                      _error!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.statusError,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // 2 Yayın Seçeneği: Keşfet vs Gruplar
                  Text(
                    context.t('addApp.modeTitle'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ModeOptionTile(
                    selected: _mode == ListingPublishMode.discover,
                    title: context.t('addApp.modeDiscoverTitle'),
                    subtitle: context.t('addApp.modeDiscoverSub', {
                      'slotCost': '${AppEconomy.discoverSlotCost}',
                    }),
                    onTap: () => setState(() {
                      _mode = ListingPublishMode.discover;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 8),
                  _ModeOptionTile(
                    selected: _mode == ListingPublishMode.group,
                    title: context.t('addApp.modeGroupTitle'),
                    subtitle: context.t('addApp.modeGroupSub', {
                      'entry': '${terms.canJoin ? terms.entryPoints : AppEconomy.groupEntryTotalPoints}',
                      'refund': '${terms.canJoin ? terms.refundPoints : AppEconomy.groupRefundableDeposit}',
                      'fee': '${terms.canJoin ? terms.feePoints : AppEconomy.groupPlatformBurnFee}',
                    }),
                    onTap: () => setState(() {
                      _mode = ListingPublishMode.group;
                      _error = null;
                    }),
                  ),

                  if (_mode == ListingPublishMode.discover) ...[
                    const SizedBox(height: 14),
                    Text(
                      context.t('addApp.slotsLabel'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final n in _slotPackages)
                          ChoiceChip(
                            label: Text(
                              '$n = ${n * AppEconomy.discoverSlotCost} ${context.t('common.pts')}',
                            ),
                            selected: _discoverSlots == n,
                            onSelected: (_) =>
                                setState(() => _discoverSlots = n),
                          ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.t('addApp.costTotal', {'n': '$cost'}),
                          style: kMono.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: hasEnough ? c.textPrimary : c.statusWarn,
                          ),
                        ),
                      ),
                      if (!hasEnough)
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            app.goTab(0);
                          },
                          child: Text(context.t('groups.goDiscover')),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const HairlineDivider(),
                  const SizedBox(height: 16),

                  // Canlı ikon önizleme
                  Row(
                    children: [
                      AppIconBadge(
                        seedId: 'preview',
                        categoryKey: _categoryKey,
                        iconIndex: _iconIndex,
                        colorIndex: _colorIndex,
                        size: 56,
                        radius: 14,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _nameCtrl.text.trim().isEmpty
                                  ? context.t('addApp.name')
                                  : _nameCtrl.text.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_devCtrl.text.trim().isEmpty ? context.t('addApp.developer') : _devCtrl.text.trim()} · ${context.t(_categoryKey)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Text(
                    context.t('addApp.pickIcon'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < AppIconBadge.iconChoices.length; i++)
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() => _iconIndex = i),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _iconIndex == i
                                  ? c.accent.withValues(alpha: 0.16)
                                  : c.surfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _iconIndex == i
                                    ? c.accent
                                    : c.borderSubtle,
                              ),
                            ),
                            child: Icon(
                              AppIconBadge.iconChoices[i],
                              color: _iconIndex == i
                                  ? c.accent
                                  : c.textSecondary,
                              size: 22,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.t('addApp.pickColor'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var i = 0; i < AppIconBadge.colorChoices.length; i++)
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => setState(() => _colorIndex = i),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppIconBadge.colorChoices[i].$2,
                                  border: Border.all(
                                    color: _colorIndex == i
                                        ? c.textPrimary
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                                child: _colorIndex == i
                                    ? Icon(
                                        Icons.check_rounded,
                                        color: AppIconBadge.colorChoices[i].$1,
                                        size: 16,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameCtrl,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: context.t('addApp.name'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _devCtrl,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: context.t('addApp.developer'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.t('addApp.category'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final cat in _categories)
                        ChoiceChip(
                          label: Text(context.t(cat)),
                          selected: _categoryKey == cat,
                          onSelected: (_) => setState(() => _categoryKey = cat),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _playLinkCtrl,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: context.t('addApp.playLink'),
                      hintText: context.t('addApp.playLinkHint'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteCtrl,
                    minLines: 2,
                    maxLines: 4,
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: context.t('addApp.note'),
                      hintText: context.t('addApp.noteHint'),
                      alignLabelWithHint: true,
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
              child: ActionButton(
                label: context.t('addApp.submit'),
                busy: _saving,
                onPressed: _saving ? null : _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeOptionTile extends StatelessWidget {
  const _ModeOptionTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: selected ? c.accent : c.borderSubtle,
      child: Row(
        children: [
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: selected ? c.accent : c.textMuted,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
