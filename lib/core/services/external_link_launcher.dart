import 'package:flutter/services.dart';

/// Harici Play Store / web bağlantılarını ve yüklü hedef uygulamayı izin eklemeden güvenli biçimde açar.
abstract class ExternalLinkLauncher {
  Future<bool> openUrl(String url);

  Future<bool> launchApp(String packageName, {String? fallbackUrl});
}

/// Android `MainActivity.kt` içindeki `ACTION_VIEW` ve `getLaunchIntentForPackage` `MethodChannel` adaptörü.
class MethodChannelExternalLinkLauncher implements ExternalLinkLauncher {
  const MethodChannelExternalLinkLauncher();

  static const MethodChannel _channel =
      MethodChannel('com.betakilit.betakilit/external_link');

  @override
  Future<bool> openUrl(String url) async {
    final clean = url.trim();
    if (!(clean.startsWith('https://') || clean.startsWith('market://'))) {
      return false;
    }
    try {
      final ok = await _channel.invokeMethod<bool>('openUrl', {'url': clean});
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> launchApp(String packageName, {String? fallbackUrl}) async {
    final cleanPkg = packageName.trim();
    final cleanFallback = fallbackUrl?.trim() ?? '';
    try {
      final ok = await _channel.invokeMethod<bool>('launchApp', {
        'packageName': cleanPkg,
        'fallbackUrl': cleanFallback,
      });
      return ok ?? false;
    } on MissingPluginException {
      if (cleanFallback.isNotEmpty) return openUrl(cleanFallback);
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// Testler için bellek içi bağlantı ve uygulama açıcı.
class MockExternalLinkLauncher implements ExternalLinkLauncher {
  MockExternalLinkLauncher({this.result = true});

  final bool result;
  final List<String> openedUrls = [];
  final List<String> launchedPackages = [];

  @override
  Future<bool> openUrl(String url) async {
    openedUrls.add(url);
    return result;
  }

  @override
  Future<bool> launchApp(String packageName, {String? fallbackUrl}) async {
    launchedPackages.add(packageName);
    if (fallbackUrl != null && fallbackUrl.isNotEmpty) {
      openedUrls.add(fallbackUrl);
    }
    return result;
  }
}
