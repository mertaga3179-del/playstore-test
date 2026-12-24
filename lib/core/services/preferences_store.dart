import 'package:shared_preferences/shared_preferences.dart';

class PrefKeys {
  PrefKeys._();

  static const lang = 'betakilit.lang';
  static const theme = 'betakilit.theme';
  static const remindersEnabled = 'betakilit.reminders_enabled';
  static const onboardingSeen = 'betakilit.onboarding_seen';
  static const sessionSummary = 'betakilit.session_summary';
  static const playConsoleGuideSteps = 'betakilit.play_console_guide_steps';
  static const pushPromptShown = 'betakilit.push_prompt_shown';
  static const prefGroupReminders = 'betakilit.notif.group_reminders';
  static const prefAppUpdates = 'betakilit.notif.app_updates';
  static const prefCampaigns = 'betakilit.notif.campaigns';
  static const dismissedNotificationIds = 'betakilit.notif.dismissed_ids';
  static const googleGroupSetupDone = 'betakilit.google_group_setup_done';
}

/// Kalıcı yerel tercih deposu soyutlaması.
abstract class PreferencesStore {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<bool?> getBool(String key);
  Future<void> setBool(String key, bool value);
  Future<void> remove(String key);
  Future<void> clear();
}

/// Testler ve yerel simülasyonlar için bellek içi depo.
class InMemoryPreferencesStore implements PreferencesStore {
  InMemoryPreferencesStore([Map<String, Object>? backing])
      : _data = backing ?? <String, Object>{};

  final Map<String, Object> _data;

  Map<String, Object> get snapshot => Map<String, Object>.unmodifiable(_data);

  @override
  Future<String?> getString(String key) async {
    final v = _data[key];
    return v is String ? v : null;
  }

  @override
  Future<void> setString(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<bool?> getBool(String key) async {
    final v = _data[key];
    return v is bool ? v : null;
  }

  @override
  Future<void> setBool(String key, bool value) async {
    _data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }

  @override
  Future<void> clear() async {
    _data.clear();
  }
}

/// `shared_preferences` tabanlı gerçek kalıcı depo adaptörü.
class SharedPreferencesStore implements PreferencesStore {
  SharedPreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<PreferencesStore> create() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return SharedPreferencesStore(prefs);
    } catch (_) {
      return InMemoryPreferencesStore();
    }
  }

  @override
  Future<String?> getString(String key) async => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  Future<bool?> getBool(String key) async => _prefs.getBool(key);

  @override
  Future<void> setBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }

  @override
  Future<void> clear() async {
    await _prefs.clear();
  }
}
