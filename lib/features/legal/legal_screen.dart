import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/legal/legal_documents.dart';
import '../../core/widgets.dart';

/// Uygulama içi Gizlilik Politikası ve Kullanım Koşulları ekranı (TR/EN).
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.type});

  final LegalDocType type;

  @override
  Widget build(BuildContext context) {
    final doc = LegalDocumentBuilder.build(type, context.app.lang);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title),
        actions: [
          IconButton(
            tooltip: context.t('common.copy'),
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final msg = context.t('common.copied');
              await Clipboard.setData(ClipboardData(text: doc.toPlainText()));
              messenger.showSnackBar(SnackBar(content: Text(msg)));
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              doc.updatedLabel,
              style: TextStyle(fontSize: 13, color: cs.secondary),
            ),
            const SizedBox(height: 12),
            for (final s in doc.sections)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.heading,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(s.body, style: const TextStyle(height: 1.45)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
