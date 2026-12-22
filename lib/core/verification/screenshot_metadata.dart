import '../services/clock.dart';

class ScreenshotMetadata {
  const ScreenshotMetadata({this.createdAtUtc});

  /// Ekran görüntüsünün oluşturulma zamanı (UTC). Okunamadıysa null.
  final DateTime? createdAtUtc;

  bool get isMissing => createdAtUtc == null;
}

/// Seçilen ekran görüntüsünün oluşturulma zamanını okur.
/// Gerçek uygulama (EXIF / MediaStore) ileride bu arayüzü uygular.
abstract class ScreenshotMetadataReader {
  Future<ScreenshotMetadata> read(String source);
}

class MockScreenshotMetadataReader implements ScreenshotMetadataReader {
  MockScreenshotMetadataReader({this.fallback = const ScreenshotMetadata()});

  final Map<String, ScreenshotMetadata> _entries = {};
  ScreenshotMetadata fallback;

  void put(String source, DateTime? createdAt) {
    _entries[source] = ScreenshotMetadata(createdAtUtc: createdAt?.toUtc());
  }

  @override
  Future<ScreenshotMetadata> read(String source) async =>
      _entries[source] ?? fallback;
}

enum TimestampVerdict { fresh, stale, missing, future }

/// Taze/eski/gelecek kararı. Saat yalnızca [Clock] üzerinden okunur;
/// cihaz saatini oynatmak sonucu etkilemez.
class TimestampPolicy {
  TimestampPolicy._();

  static const maxAge = Duration(minutes: 5);
  static const futureTolerance = Duration(minutes: 2);

  static TimestampVerdict evaluate(ScreenshotMetadata m, Clock clock) {
    final created = m.createdAtUtc;
    if (created == null) return TimestampVerdict.missing;
    final age = clock.now().difference(created.toUtc());
    if (age > maxAge) return TimestampVerdict.stale;
    if (age < -futureTolerance) return TimestampVerdict.future;
    return TimestampVerdict.fresh;
  }
}
