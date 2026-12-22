import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../models/models.dart';

/// Sade, teknik alan içermeyen Yeni Uygulama Ekle ekranı.
class AddAppScreen extends StatefulWidget {
  const AddAppScreen({super.key});

  @override
  State<AddAppScreen> createState() => _AddAppScreenState();
}

class _AddAppScreenState extends State<AddAppScreen> {
  final _nameCtrl = TextEditingController();
  final _devCtrl = TextEditingController();
  final _playLinkCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  int _iconIndex = 0;
  int _colorIndex = 0;
  String _categoryKey = 'cat.tools';
  String? _error;
  bool _saving = false;

  static const List<String> _categories = [
    'cat.finance',
    'cat.health',
    'cat.games',
    'cat.tools',
    'cat.productivity',
    'cat.education',
    'cat.other',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _devCtrl.dispose();
    _playLinkCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final app = context.app;
    final name = _nameCtrl.text.trim();
    final dev = _devCtrl.text.trim();
    final link = _playLinkCtrl.text.trim();
    final note = _noteCtrl.text.trim();

    String? err;
    if (!app.canOpenListing) {
      err = context.t('dev.errTrust');
    } else if (name.length < 2) {
      err = context.t('addApp.errName');
    } else if (dev.length < 2) {
      err = context.t('addApp.errDev');
    } else if (link.isNotEmpty && !link.startsWith('https://play.google.com/')) {
      err = context.t('addApp.errPlayLink');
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
        'tr': note.isEmpty ? '$name kapalı beta test ve QA geri bildirimi.' : note,
        'en': note.isEmpty ? '$name closed beta testing and QA feedback.' : note,
      },
      categoryKey: _categoryKey,
      reward: 100,
      verificationMode: VerificationMode.screenshotOcr,
      filledSlots: 0,
      totalSlots: AppConfig.maxSlotTarget,
      sizeMb: 12.0,
      groupUrl: 'https://groups.google.com/g/${slug.isEmpty ? 'betakilit' : slug}-beta',
      playUrl: link.isNotEmpty
          ? link
          : 'https://play.google.com/apps/testing/com.example.${slug.isEmpty ? 'app' : slug}',
      isOwn: true,
      iconIndex: _iconIndex,
      colorIndex: _colorIndex,
    );

    final messenger = ScaffoldMessenger.of(context);
    final okMsg = context.t('addApp.added');
    final navigator = Navigator.of(context);
    await app.addMyListing(listing);
    if (!mounted) return;
    navigator.pop(listing);
    messenger.showSnackBar(SnackBar(content: Text(okMsg)));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.t('addApp.title'))),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  if (_error != null) NoticeStrip(text: _error!, error: true),
                  AppCard(
                    child: Row(
                      children: [
                        AppIconBadge(
                          seedId: 'preview',
                          categoryKey: _categoryKey,
                          iconIndex: _iconIndex,
                          colorIndex: _colorIndex,
                          size: 64,
                          radius: 16,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.t('addApp.previewLabel'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _nameCtrl.text.trim().isEmpty
                                    ? context.t('addApp.name')
                                    : _nameCtrl.text.trim(),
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
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.t('addApp.pickIcon'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.textSecondary,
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
                                onTap: () => setState(() => _iconIndex = i),
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: _iconIndex == i
                                        ? c.accentBlue.withValues(alpha: 0.2)
                                        : c.surfaceElevated,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _iconIndex == i
                                          ? c.accentBlue
                                          : c.borderSubtle,
                                      width: _iconIndex == i ? 1.8 : 1,
                                    ),
                                  ),
                                  child: Icon(
                                    AppIconBadge.iconChoices[i],
                                    color: _iconIndex == i
                                        ? c.accentBlueLight
                                        : c.textSecondary,
                                    size: 22,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.t('addApp.pickColor'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (var i = 0;
                                i < AppIconBadge.colorChoices.length;
                                i++)
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => setState(() => _colorIndex = i),
                                child: Container(
                                  width: 36,
                                  height: 36,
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
                                          ? Colors.white
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: _colorIndex == i
                                      ? const Icon(Icons.check_rounded,
                                          color: Colors.white, size: 18)
                                      : null,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _nameCtrl,
                          onChanged: (_) => setState(() {}),
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: context.t('addApp.name'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _devCtrl,
                          onChanged: (_) => setState(() {}),
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: context.t('addApp.developer'),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.t('addApp.category'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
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
                                onSelected: (_) =>
                                    setState(() => _categoryKey = cat),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _playLinkCtrl,
                          keyboardType: TextInputType.url,
                          textInputAction: TextInputAction.next,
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
                          decoration: InputDecoration(
                            labelText: context.t('addApp.note'),
                            hintText: context.t('addApp.noteHint'),
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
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
