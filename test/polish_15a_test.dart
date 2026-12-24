import 'dart:io';

import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/apps/add_app_screen.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppState> _makeState({
  int availablePoints = 15,
  bool dark = true,
}) async {
  final clock = FakeClock(DateTime.utc(2026, 6, 1, 10, 0));
  final repo = MockRepository(clock: clock);
  final prefs = InMemoryPreferencesStore({
    PrefKeys.onboardingSeen: true,
    PrefKeys.theme: dark ? 'dark' : 'light',
    PrefKeys.lang: 'tr',
  });
  final state = AppState(repo, prefs: prefs);
  await state.init();
  await state.signInWithGoogle();
  state.discoverEarnedPoints = availablePoints;
  state.wallet.available = availablePoints;
  return state;
}

void main() {
  group('Parça 15A — AddAppScreen, Metin Temizliği ve 360x800 Ölçek', () {
    test('lib/ altında hiçbir dosyada "kasma" kelimesi bulunmaz', () {
      final libDir = Directory('lib');
      final offenders = <String>[];
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final content = entity.readAsStringSync().toLowerCase();
          if (content.contains('kasma')) {
            offenders.add(entity.path);
          }
        }
      }
      expect(offenders, isEmpty);
    });

    for (final dark in [true, false]) {
      testWidgets(
          'AddAppScreen (dark=$dark, 1.3x): doğru çarpım, hizmet payı, üstte Uygulama adı ve yetersiz bakiyede pasif buton',
          (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final state = await _makeState(availablePoints: 15, dark: dark);
        await tester.pumpWidget(
          AppScope(
            state: state,
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: state.themeMode,
              builder: (ctx, c) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  textScaler: const TextScaler.linear(1.3),
                ),
                child: c!,
              ),
              home: const AddAppScreen(
                initialMode: ListingPublishMode.discover,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Doğru çarpım ve hizmet payı
        expect(find.text('4 testçi × 25 Puan = 100 Puan'), findsOneWidget);
        expect(
          find.text('Her testçi +15 Puan kazanır, 10 Puan hizmet payı.'),
          findsOneWidget,
        );
        expect(find.textContaining('sistemde yakılır'), findsNothing);

        // Uygulama adı alanı ekranın üst kısmında hemen görünür
        expect(find.text('Uygulama adı'), findsOneWidget);

        // Yetersiz bakiye (15 < 100): 85 Puan eksik görünür ve gönderim butonu pasiftir
        expect(find.textContaining('85 Puan eksik'), findsWidgets);
        final actionButton = tester.widget<ActionButton>(
          find.byType(ActionButton).last,
        );
        expect(actionButton.onPressed, isNull);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
