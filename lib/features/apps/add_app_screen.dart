import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../models/models.dart';

/// 2 Yayın Seçenekli Yeni Uygulama Ekle ekranı: Keşfet (25/hak) veya Kapalı Beta (120).
class AddAppScreen extends StatefulWidget {
  const AddAppScreen({super.key, this.initialMode});

  final ListingPublishMode? initialMode;

  @override
  State<AddAppScreen> createState() => _AddAppScreenState();
}

class _AddAppScreenState extends State<AddAppScreen> {
  final _nameCtrl = TextEditingController();
  final _devCtrl = TextEditingController();
  final _iconUrlCtrl = TextEditingController();
  final _playLinkCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _instructionsCtrl = TextEditingController();
  final _imagePicker = ImagePicker();

  ListingPublishMode _mode = ListingPublishMode.discover;
  int _discoverSlots = AppEconomy.discoverDefaultSlots;
  int _iconIndex = 0;
  int _colorIndex = 0;
  Uint8List? _pickedIconBytes;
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
          : (terms.canJoin
              ? terms.entryPoints
              : AppEconomy.groupEntryTotalPoints);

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
    _iconUrlCtrl.dispose();
    _playLinkCtrl.dispose();
    _noteCtrl.dispose();
    _instructionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDeviceIcon() async {
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 90,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted || bytes.isEmpty) return;
      HapticFeedback.selectionClick();
      setState(() => _pickedIconBytes = bytes);
    } on MissingPluginException {
      // Test veya masaüstü ortamında sessizce yedek ikona düşer.
    } on PlatformException {
      // Kullanıcı iptali veya seçici hatasında çökmeden devam eder.
    }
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
    final instructions = _instructionsCtrl.text.trim();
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

    final rawIconUrl = _iconUrlCtrl.text.trim();
    final validIconUrl =
        AppIconBadge.isValidHttpsIconUrl(rawIconUrl) ? rawIconUrl : null;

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
      iconUrl: validIconUrl,
      iconBytes: _pickedIconBytes,
      publishMode: _mode,
      groupDay: 1,
      testInstructions: instructions.isEmpty ? null : instructions,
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
    final isDiscover = _mode == ListingPublishMode.discover;

    return Scaffold(
      appBar: AppBar(title: Text(context.t('addApp.title'))),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              children: [
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: c.errorSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.errorBorder),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.statusError,
                      ),
                    ),
                  ),
                ],

                // 1) Prototipteki 2'li mod geçişi (Keşfet vs Kapalı Beta)
                _AddModeSegment(
                  isDiscover: isDiscover,
                  discoverLabel: context.t('addApp.modeDiscoverTitle'),
                  groupLabel: context.t('addApp.modeGroupTitle'),
                  onChanged: (discover) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _mode = discover
                          ? ListingPublishMode.discover
                          : ListingPublishMode.group;
                      _error = null;
                    });
                  },
                ),
                const SizedBox(height: 10),

                // 2) Uygulama adı, Play Store linki ve geliştirici — üstte hemen görünür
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
                  controller: _devCtrl,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: context.t('addApp.developer'),
                  ),
                ),
                const SizedBox(height: 12),

                // 3) Mod maliyet kartı + canlı testçi × 25 Puan = toplam hesabı
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDiscover
                            ? context.t('addApp.modeDiscoverSub', {
                                'slotCost': '${AppEconomy.discoverSlotCost}',
                              })
                            : context.t('addApp.modeGroupSub', {
                                'entry':
                                    '${terms.canJoin ? terms.entryPoints : AppEconomy.groupEntryTotalPoints}',
                                'refund':
                                    '${terms.canJoin ? terms.refundPoints : AppEconomy.groupRefundableDeposit}',
                                'fee':
                                    '${terms.canJoin ? terms.feePoints : AppEconomy.groupPlatformBurnFee}',
                              }),
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                      ),
                      if (isDiscover) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final n in _slotPackages)
                              ChoiceChip(
                                label: Text(
                                  context.t('addApp.slotPkg', {
                                    'n': '$n',
                                    'cost': '${n * AppEconomy.discoverSlotCost}',
                                  }),
                                ),
                                selected: _discoverSlots == n,
                                onSelected: (_) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _discoverSlots = n);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.t('addApp.discoverFormula', {
                            'n': '$_discoverSlots',
                            'unit': '${AppEconomy.discoverSlotCost}',
                            'total':
                                '${_discoverSlots * AppEconomy.discoverSlotCost}',
                          }),
                          style: kMono.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: hasEnough ? c.textPrimary : c.statusWarn,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.t('addApp.discoverBreakdown', {
                            'reward': '${AppEconomy.discoverRewardPoints}',
                            'fee':
                                '${AppEconomy.discoverSlotCost - AppEconomy.discoverRewardPoints}',
                          }),
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: c.textSecondary,
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 10),
                        Text(
                          context.t('addApp.costTotal', {'n': '$cost'}),
                          style: kMono.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: hasEnough ? c.textPrimary : c.statusWarn,
                          ),
                        ),
                      ],
                      if (!hasEnough) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.t('addApp.missingBalance', {
                                  'missing': '${cost - app.wallet.available}',
                                }),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: c.statusWarn,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).pop();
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
                const SizedBox(height: 14),

                // 4) Kategori ve kısa test notu
                Text(
                  context.t('addApp.category'),
                  style: TextStyle(
                    fontSize: 12.5,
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
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  minLines: 2,
                  maxLines: 4,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: context.t('addApp.note'),
                    hintText: context.t('addApp.noteHint'),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _instructionsCtrl,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 280,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: context.t('addApp.instructionsLabel'),
                    hintText: context.t('addApp.instructionsHint'),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 14),

                // 5) Kompakt ikon önizleme + isteğe bağlı ikon URL / yedek ikon-renk (altta)
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppIconBadge(
                            seedId: 'preview',
                            categoryKey: _categoryKey,
                            iconIndex: _iconIndex,
                            colorIndex: _colorIndex,
                            iconUrl: _iconUrlCtrl.text.trim(),
                            iconBytes: _pickedIconBytes,
                            size: 46,
                            radius: 13,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _nameCtrl.text.trim().isEmpty
                                      ? context.t('addApp.iconSection')
                                      : _nameCtrl.text.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_devCtrl.text.trim().isEmpty ? context.t('addApp.developer') : _devCtrl.text.trim()} · ${context.t(_categoryKey)}',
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
                      const SizedBox(height: 12),
                      TextField(
                        controller: _iconUrlCtrl,
                        onChanged: (_) => setState(() {}),
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: c.surfaceElevated,
                          labelText: context.t('addApp.iconUrlLabel'),
                          hintText: context.t('addApp.iconUrlHint'),
                          suffixIcon: _iconUrlCtrl.text.isNotEmpty
                              ? IconButton(
                                  tooltip: context.t('addApp.clearPickedIcon'),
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
                                    _iconUrlCtrl.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Theme(
                        data: Theme.of(context).copyWith(
                          dividerColor: Colors.transparent,
                        ),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: const EdgeInsets.only(top: 6),
                          initiallyExpanded: false,
                          title: Text(
                            '${context.t('addApp.pickIcon')} / ${context.t('addApp.pickColor')}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: c.textSecondary,
                            ),
                          ),
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: _pickDeviceIcon,
                                    icon: const Icon(
                                      Icons.photo_library_outlined,
                                      size: 17,
                                    ),
                                    label: Text(
                                      context.t('addApp.pickPhotoIcon'),
                                    ),
                                  ),
                                  if (_pickedIconBytes != null)
                                    TextButton(
                                      onPressed: () => setState(
                                        () => _pickedIconBytes = null,
                                      ),
                                      child: Text(
                                        context.t('addApp.clearPickedIcon'),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (var i = 0;
                                    i < AppIconBadge.iconChoices.length;
                                    i++)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () =>
                                        setState(() => _iconIndex = i),
                                    child: Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: _iconIndex == i
                                            ? c.accentSoft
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
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (var i = 0;
                                    i < AppIconBadge.colorChoices.length;
                                    i++)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () =>
                                        setState(() => _colorIndex = i),
                                    child: SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: Center(
                                        child: Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              colors: [
                                                AppIconBadge.colorChoices[i].$1,
                                                AppIconBadge.colorChoices[i].$2,
                                              ],
                                            ),
                                            border: Border.all(
                                              color: _colorIndex == i
                                                  ? c.textPrimary
                                                  : Colors.transparent,
                                              width: 2.5,
                                            ),
                                          ),
                                          child: _colorIndex == i
                                              ? const Icon(
                                                  Icons.check_rounded,
                                                  color: Colors.white,
                                                  size: 16,
                                                )
                                              : null,
                                        ),
                                      ),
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
              ],
            ),
          ),

          // Opak sabit alt bar
          Container(
            decoration: BoxDecoration(
              color: c.surfaceOpaque,
              border: Border(top: BorderSide(color: c.borderSubtle, width: 1)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!hasEnough) ...[
                      Text(
                        context.t('addApp.missingBalance', {
                          'missing': '${cost - app.wallet.available}',
                        }),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.statusWarn,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    ActionButton(
                      label: isDiscover
                          ? context.t('addApp.submitDiscover', {'cost': '$cost'})
                          : context.t('addApp.submitGroup', {'cost': '$cost'}),
                      busy: _saving,
                      onPressed: (_saving || !hasEnough) ? null : _submit,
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

class _AddModeSegment extends StatelessWidget {
  const _AddModeSegment({
    required this.isDiscover,
    required this.discoverLabel,
    required this.groupLabel,
    required this.onChanged,
  });

  final bool isDiscover;
  final String discoverLabel;
  final String groupLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                left: isDiscover ? 0 : halfWidth,
                top: 0,
                bottom: 0,
                width: halfWidth,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      color: c.surfaceCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: c.borderStrong, width: 1),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => onChanged(true),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          discoverLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isDiscover ? c.textPrimary : c.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => onChanged(false),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          groupLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color:
                                !isDiscover ? c.textPrimary : c.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
