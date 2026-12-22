import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import 'app_state.dart';
import 'l10n.dart';

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension AppContext on BuildContext {
  AppState get app => AppScope.of(this);

  String t(String key, [Map<String, String>? args]) =>
      translate(app.lang, key, args);

  String modeLabel(VerificationMode m) => t('mode.${m.name}');
}
