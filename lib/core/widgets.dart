import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'theme/app_theme.dart';

/// Yumuşak kenarlıklı modern kart (`AppCard` tabanlı).
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.backgroundColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: padding,
      borderColor: borderColor,
      backgroundColor: backgroundColor,
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SectionHeader(text, trailing: trailing);
  }
}

/// Küçük, yumuşak dolgulu etiket.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color, this.mono = false});
  final String text;
  final Color? color;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return StatusPill(text, color: color, mono: mono);
  }
}

/// Uyarı / bildirim şeridi (duraklatılma riski, onay, hata vb.).
class NoticeStrip extends StatelessWidget {
  const NoticeStrip({
    super.key,
    required this.text,
    this.title,
    this.error = false,
    this.ok = false,
    this.onDismiss,
  });
  final String text;
  final String? title;
  final bool error;
  final bool ok;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final color = ok
        ? c.accentGreen
        : error
            ? c.accentRed
            : c.accentAmber;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: BorderRadius.circular(AppTheme.inputRadius),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
            color: color,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: TextStyle(fontWeight: FontWeight.w600, color: color),
                  ),
                Text(text, style: TextStyle(color: c.textPrimary, fontSize: 13.5)),
              ],
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              icon: Icon(Icons.close_rounded, size: 18, color: c.textSecondary),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.standard,
            ),
        ],
      ),
    );
  }
}

/// Üst özet şeridi: Kullanılabilir Puan / Kilitli Puan / Güven Skoru.
class WalletBar extends StatelessWidget {
  const WalletBar({super.key});

  @override
  Widget build(BuildContext context) {
    final w = context.app.wallet;
    final c = AppColors.of(context);
    final divider = Container(
      width: 1,
      height: 36,
      color: c.borderSubtle,
    );
    final trustText =
        w.hasTrustScore ? '${w.trust}%' : context.t('wallet.trustNew');
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Row(
        children: [
          _cell(context, context.t('wallet.available'), '${w.available}',
              c.textPrimary),
          divider,
          _cell(context, context.t('wallet.locked'), '${w.locked}',
              c.textSecondary),
          divider,
          _cell(context, context.t('wallet.trust'), trustText, c.accent),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, String label, String value, Color accent) {
    final c = AppColors.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: kMono.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class KeyValueRow extends StatelessWidget {
  const KeyValueRow(
    this.label,
    this.value, {
    super.key,
    this.mono = false,
    this.singleLineValue = false,
  });

  final String label;
  final String value;
  final bool mono;
  final bool singleLineValue;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: TextStyle(color: c.textSecondary)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: singleLineValue ? 1 : null,
              overflow: singleLineValue ? TextOverflow.ellipsis : null,
              softWrap: !singleLineValue,
              style: (mono ? kMono : const TextStyle()).copyWith(
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
