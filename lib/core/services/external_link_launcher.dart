import 'package:flutter/services.dart';

/// Yüklü bir hedef uygulamayı doğrudan başlatma denemesinin sonucu.
enum AppLaunchStatus {
  opened,
  openedStore,
  notVisibleOrNotInstalled,
  error,
}

/// Harici Play Store / web bağlantılarını ve yüklü hedef uygulamayı izin eklemeden güvenli biçimde açar.
abstract class ExternalLinkLauncher {
  Future<bool> openUrl(String url);

  Future<AppLaunchStatus> launchApp(String packageName);

  Future<bool> openPlayStoreListing(String packageName);
}

/// Android `MainActivity.kt` içindeki `ACTION_VIEW` ve doğrudan launcher intent `MethodChannel` adaptörü.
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
  Future<AppLaunchStatus> launchApp(String packageName) async {
    final cleanPkg = packageName.trim();
    if (cleanPkg.isEmpty) return AppLaunchStatus.notVisibleOrNotInstalled;
    try {
      final status = await _channel.invokeMethod<String>('launchApp', {
        'packageName': cleanPkg,
      });
      return switch (status) {
        'opened' => AppLaunchStatus.opened,
        'opened_store' => AppLaunchStatus.openedStore,
        'not_visible_or_not_installed' =>
          AppLaunchStatus.notVisibleOrNotInstalled,
        _ => AppLaunchStatus.error,
      };
    } on MissingPluginException {
      return AppLaunchStatus.notVisibleOrNotInstalled;
    } on PlatformException {
      return AppLaunchStatus.error;
    }
  }

  @override
  Future<bool> openPlayStoreListing(String packageName) async {
    final cleanPkg = packageName.trim();
    if (cleanPkg.isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('openPlayStoreListing', {
        'packageName': cleanPkg,
      });
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// Testler için bellek içi bağlantı ve uygulama açıcı.
class MockExternalLinkLauncher implements ExternalLinkLauncher {
  MockExternalLinkLauncher({
    this.result = true,
    this.launchStatus = AppLaunchStatus.opened,
  });

  final bool result;
  final AppLaunchStatus launchStatus;
  final List<String> openedUrls = [];
  final List<String> launchedPackages = [];
  final List<String> openedStorePackages = [];

  @override
  Future<bool> openUrl(String url) async {
    openedUrls.add(url);
    return result;
  }

  @override
  Future<AppLaunchStatus> launchApp(String packageName) async {
    launchedPackages.add(packageName);
    return launchStatus;
  }

  @override
  Future<bool> openPlayStoreListing(String packageName) async {
    openedStorePackages.add(packageName);
    openedUrls.add('https://play.google.com/store/apps/details?id=$packageName');
    return result;
  }
}
