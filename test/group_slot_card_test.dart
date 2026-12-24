import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/groups/group_detail_screen.dart';
import 'package:betakilit/features/groups/group_slot_card.dart';
import 'package:betakilit/features/groups/groups_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppState> _makeState({
  required bool dark,
  int availablePoints = 15,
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

Widget _wrap(AppState state, Widget child, {double scale = 1.0}) {
  return AppScope(
    state: state,
    child: AnimatedBuilder(
      animation: state,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: state.themeMode,
        builder: (ctx, c) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(
            textScaler: TextScaler.linear(scale),
          ),
          child: c!,
        ),
        home: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  group('Parça 15B — 8×2 GroupSlotCard ve Grubu İncele (GroupDetailScreen)', () {
    for (final dark in [true, false]) {
      testWidgets(
          'GroupSlotCard tam 16 slot (8×2) çizer ve 360x800 (dark=$dark, 1.3x) taşmaz',
          (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final state = await _makeState(dark: dark, availablePoints: 15);
        final openGroup = state.groups.firstWhere((g) => g.isOpen);

        await tester.pumpWidget(
          _wrap(
            state,
            Padding(
              padding: const EdgeInsets.all(16),
              child: GroupSlotCard(
                group: openGroup,
                terms: state.groupEntryTerms,
                onInspect: () {},
              ),
            ),
            scale: 1.3,
          ),
        );
        await tester.pumpAndSettle();

        for (var i = 0; i < 16; i++) {
          expect(
            find.byKey(ValueKey('group-slot-${openGroup.id}-$i')),
            findsOneWidget,
          );
        }
        expect(find.text('5/16'), findsOneWidget);
        expect(find.text('Grubu İncele'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'Bakiye 15 Puan (<120) iken Grubu İncele açılır; 4 aşama, 2×2 kural, pasif buton ve 105 Puan eksik görünür',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = await _makeState(dark: true, availablePoints: 15);
      await tester.pumpWidget(
        _wrap(state, const GroupsScreen(), scale: 1.3),
      );
      await tester.pumpAndSettle();

      // Düşük bakiyede bile "Grubu İncele" tıklanabilir
      await tester.tap(find.text('Grubu İncele').first);
      await tester.pumpAndSettle();

      expect(find.byType(GroupDetailScreen), findsOneWidget);
      expect(find.text('105 Puan eksik'), findsOneWidget);
      expect(find.text("Keşfet'ten puan kazan"), findsOneWidget);

      // Katılım butonu pasif olmalı
      final joinBtn = tester.widget<ActionButton>(find.byType(ActionButton).last);
      expect(joinBtn.onPressed, isNull);

      // Dolu bir slota dokununca üye alt sayfası açılır (en üstteyken)
      final openGroup = state.groups.firstWhere((g) => g.isOpen);
      final firstSlot = find.descendant(
        of: find.byType(GroupDetailScreen),
        matching: find.byKey(ValueKey('group-slot-${openGroup.id}-0')),
      );
      await tester.tap(firstSlot);
      await tester.pumpAndSettle();
      expect(find.text(openGroup.members.first.appName), findsOneWidget);
      Navigator.of(tester.element(find.byType(GroupDetailScreen))).pop();
      await tester.pumpAndSettle();

      // 4 dikey aşama ve 2×2 kural özeti görünür
      final detailScroll = find
          .descendant(
            of: find.byType(GroupDetailScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final text in [
        '4 Aşamalı Süreç',
        'Katılım',
        'Kurulum',
        '14 Gün Test',
        'Rapor ve İade',
        'Kural Özeti',
        '120 Puan',
        '+15 GP',
        '3 ihtar',
        '-25 GP',
        'Günlük ekstra puan yok.',
      ]) {
        final f = find.descendant(
          of: find.byType(GroupDetailScreen),
          matching: find.text(text),
        );
        await tester.scrollUntilVisible(
          f,
          180,
          scrollable: detailScroll,
        );
        expect(f, findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  });
}
