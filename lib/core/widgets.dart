import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'theme.dart';

/// Düz, kenarlıklı yüzey.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(4);
    final content = Padding(padding: padding, child: child);
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor ?? cs.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(onTap: onTap, borderRadius: radius, child: content),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
          color: Theme.of(context).colorScheme.secondary,
        ),
      ),
    );
  }
}

/// Küçük, kenarlıklı etiket.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color, this.mono = false});
  final String text;
  final Color? color;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: c.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        text,
        style: (mono ? kMono : const TextStyle()).copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: c,
        ),
      ),
    );
  }
}

/// Uyarı şeridi (duraklatılma riski, hata vb.).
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
    final color = ok
        ? StatusColors.ok(context)
        : error
            ? Theme.of(context).colorScheme.error
            : StatusColors.warn(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ok ? Icons.check_circle_outline : Icons.warning_amber_rounded,
              color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(title!,
                      style: TextStyle(fontWeight: FontWeight.w800, color: color)),
                Text(text),
              ],
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              icon: const Icon(Icons.close, size: 18),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.standard,
            ),
        ],
      ),
    );
  }
}

/// Üst bilgi şeridi: Kullanılabilir Puan / Kilitli Puan / Güven Skoru.
class WalletBar extends StatelessWidget {
  const WalletBar({super.key});

  @override
  Widget build(BuildContext context) {
    final w = context.app.wallet;
    final divider = Container(
      width: 1,
      height: 36,
      color: Theme.of(context).colorScheme.outline,
    );
    return Panel(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        children: [
          _cell(context, context.t('wallet.available'), '${w.available}'),
          divider,
          _cell(context, context.t('wallet.locked'), '${w.locked}'),
          divider,
          _cell(context, context.t('wallet.trust'), '${w.trust}%'),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: kMono.copyWith(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, this.mono = false});
  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(color: Theme.of(context).colorScheme.secondary)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: (mono ? kMono : const TextStyle())
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
