import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'screenshot_metadata.dart';

/// Seçilen ekran görüntüsü dosyasının değiştirilme zamanını güvenli biçimde UTC olarak okur.
/// Web, eksik dosya veya erişim hatasında çökmez; `null` döndürür (karar motoru `suspicious` verir).
class FileScreenshotMetadataReader implements ScreenshotMetadataReader {
  const FileScreenshotMetadataReader();

  @override
  Future<ScreenshotMetadata> read(String source) async {
    if (kIsWeb || source.trim().isEmpty) {
      return const ScreenshotMetadata();
    }
    try {
      final file = File(source);
      final stat = await file.stat();
      if (stat.type == FileSystemEntityType.notFound) {
        return const ScreenshotMetadata();
      }
      return ScreenshotMetadata(createdAtUtc: stat.modified.toUtc());
    } catch (_) {
      return const ScreenshotMetadata();
    }
  }
}
