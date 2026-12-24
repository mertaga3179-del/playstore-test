import '../../models/models.dart';

enum AppVersionStatus {
  upToDate,
  optionalUpdate,
  forceUpdate,
}

/// İki SemVer sürümünü (`x.y.z`, opsiyonel `+build` veya `-pre` ile) karşılaştırır.
/// `a < b` ise `-1`, eşitse `0`, `a > b` ise `1` döner.
int compareSemVer(String a, String b) {
  List<int> parse(String raw) {
    final core = raw.trim().split('+').first.split('-').first;
    final parts = core.split('.');
    return List<int>.generate(
      3,
      (i) => i < parts.length ? (int.tryParse(parts[i].trim()) ?? 0) : 0,
    );
  }

  final pa = parse(a);
  final pb = parse(b);
  for (var i = 0; i < 3; i++) {
    if (pa[i] != pb[i]) return pa[i] < pb[i] ? -1 : 1;
  }
  return 0;
}

/// Mevcut uygulama sürümünü sunucudan gelen [AppVersionConfig] ile kıyaslar.
AppVersionStatus evaluateAppVersion({
  required String currentVersion,
  required AppVersionConfig? config,
}) {
  if (config == null) return AppVersionStatus.upToDate;
  if (config.minSupportedVersion.trim().isNotEmpty &&
      compareSemVer(currentVersion, config.minSupportedVersion) < 0) {
    return AppVersionStatus.forceUpdate;
  }
  if (config.latestVersion.trim().isNotEmpty &&
      compareSemVer(currentVersion, config.latestVersion) < 0) {
    return AppVersionStatus.optionalUpdate;
  }
  return AppVersionStatus.upToDate;
}
