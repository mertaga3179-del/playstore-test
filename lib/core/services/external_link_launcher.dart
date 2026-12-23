import 'package:flutter/services.dart';

/// Harici Play Store / web bağlantılarını izin eklemeden güvenli biçimde açar.
abstract class ExternalLinkLauncher {
  Future<bool> openUrl(String url);
}

/// Android `MainActivity.kt` içindeki `ACTION_VIEW` `MethodChannel` adaptörü.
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
}

/// Testler için bellek içi bağlantı açıcı.
class MockExternalLinkLauncher implements ExternalLinkLauncher {
  MockExternalLinkLauncher({this.result = true});

  final bool result;
  final List<String> openedUrls = [];

  @override
  Future<bool> openUrl(String url) async {
    openedUrls.add(url);
    return result;
  }
}
