import 'package:betakilit/core/app_scope.dart';
import 'package:betakilit/core/app_state.dart';
import 'package:betakilit/core/auth/auth_repository.dart';
import 'package:betakilit/core/services/clock.dart';
import 'package:betakilit/core/services/preferences_store.dart';
import 'package:betakilit/core/theme/app_theme.dart';
import 'package:betakilit/data/mock_repository.dart';
import 'package:betakilit/features/apps/add_app_screen.dart';
import 'package:betakilit/features/discover/discover_detail_screen.dart';
import 'package:betakilit/features/discover/discover_screen.dart';
import 'package:betakilit/features/groups/google_group_setup_sheet.dart';
import 'package:betakilit/models/models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppState> _makeState({InMemoryPreferencesStore? prefs}) async {
  final store = prefs ?? InMemoryPreferencesStore();
  final state = AppState(
    MockRepository(clock: SystemUtcClock()),
    auth: MockAuthRepository(),
    prefs: store,
  );
  await state.init();
  await state.setLang(AppLang.tr);
  await state.signInWithEmail(
    email: 'demo@betakilit.dev',
    password: 'password123',
  );
  return state;
}

Widget _wrap(
  AppState state,
  Widget child, {
  ThemeMode themeMode = ThemeMode.dark,
  double textScale = 1.0,
}) {
  return AppScope(
    state: state,
    child: MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      builder: (context, w) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: w!,
      ),
      home: child,
    ),
  );
}

DiscoverItem _sampleItem({String? instructions}) => DiscoverItem(
      id: 'disc-inst-test',
      name: 'Not Defteri',
      developer: 'Demo Studio',
      categoryKey: 'cat.productivity',
      description: const {
        'tr': 'Hızlı not alma uygulaması.',
        'en': 'Quick note taking app.',
      },
      playStoreUrl:
          'https://play.google.com/store/apps/details?id=com.example.note',
      remainingSlots: 4,
      totalSlots: 4,
      iconIndex: 0,
      colorIndex: 0,
      testInstructions: instructions,
    );

void main() {
  testWidgets(
      'DiscoverDetailScreen shows Test talimatları when non-empty and hides when null/empty',
      (tester) async {
    final state = await _makeState();

    // 1) Dolu talimat
    await tester.pumpWidget(
      _wrap(
        state,
        DiscoverDetailScreen(
          item: _sampleItem(
            instructions: 'Giriş gerekmiyor. Ana ekrandaki not ekleme akışını dene.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test talimatları'), findsOneWidget);
    expect(
      find.text('Giriş gerekmiyor. Ana ekrandaki not ekleme akışını dene.'),
      findsOneWidget,
    );

    // 2) Boş / null talimat
    await tester.pumpWidget(
      _wrap(
        state,
        DiscoverDetailScreen(item: _sampleItem(instructions: null)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test talimatları'), findsNothing);

    await tester.pumpWidget(
      _wrap(
        state,
        DiscoverDetailScreen(item: _sampleItem(instructions: '   ')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test talimatları'), findsNothing);
  });

  testWidgets('AddAppScreen includes optional test instructions field with 280 char limit',
      (tester) async {
    final state = await _makeState();
    await tester.pumpWidget(
      _wrap(
        state,
        const AddAppScreen(initialMode: ListingPublishMode.discover),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Test talimatları (isteğe bağlı)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Test talimatları (isteğe bağlı)'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.labelText == 'Test talimatları (isteğe bağlı)',
      ),
    );
    expect(field.maxLength, 280);
  });

  testWidgets(
      'GoogleGroupSetupSheet 3-step flow without URL hides buttons, shows no fake URL, and persists completion',
      (tester) async {
    final prefs = InMemoryPreferencesStore();
    final state = await _makeState(prefs: prefs);

    await tester.pumpWidget(
      _wrap(
        state,
        Scaffold(
          body: Builder(
            builder: (ctx) => Center(
              child: ElevatedButton(
                onPressed: () => showGoogleGroupSetupSheet(ctx),
                child: const Text('Open Wizard'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Wizard'));
    await tester.pumpAndSettle();

    // Adım 1
    expect(find.text('Adım 1 / 3'), findsOneWidget);
    expect(find.text('Play Store hesabını kontrol et'), findsOneWidget);
    await tester.tap(find.text('Play Store hesabımı biliyorum'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();

    // Adım 2 (groupUrl == null)
    expect(find.text('Adım 2 / 3'), findsOneWidget);
    expect(
      find.text('Grup linki katıldığın grubun içinde paylaşılır.'),
      findsOneWidget,
    );
    expect(find.text('Google Grubunu Aç'), findsNothing);
    expect(find.text('Linki Kopyala'), findsNothing);
    expect(find.textContaining('groups.google.com/g/example'), findsNothing);

    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();

    // Adım 3
    expect(find.text('Adım 3 / 3'), findsOneWidget);
    await tester.tap(find.text('Kurulumu anladım, hazırım'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();

    expect(state.googleGroupSetupDone, isTrue);
    expect(await prefs.getBool(PrefKeys.googleGroupSetupDone), isTrue);
  });

  testWidgets('GoogleGroupSetupSheet copies valid groupUrl to clipboard',
      (tester) async {
    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<dynamic, dynamic>;
        copiedText = args['text'] as String?;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final state = await _makeState();
    const testUrl = 'https://groups.google.com/g/betakilit-qa-01';

    await tester.pumpWidget(
      _wrap(
        state,
        const Scaffold(
          body: GoogleGroupSetupSheet(groupUrl: testUrl),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Adım 1 -> Adım 2
    await tester.tap(find.text('Play Store hesabımı biliyorum'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();

    expect(find.text('Google Grubunu Aç'), findsOneWidget);
    expect(find.text('Linki Kopyala'), findsOneWidget);

    await tester.tap(find.text('Linki Kopyala'));
    await tester.pumpAndSettle();

    expect(copiedText, testUrl);
    expect(find.text('Grup linki kopyalandı.'), findsOneWidget);
  });

  testWidgets(
      'GoogleGroupSetupSheet renders with zero overflow at 360x800 in Dark and Light with 1.3x text scale',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _makeState();

    for (final mode in [ThemeMode.dark, ThemeMode.light]) {
      await tester.pumpWidget(
        _wrap(
          state,
          Scaffold(
            body: GoogleGroupSetupSheet(
              key: ValueKey('wizard_${mode.name}'),
              groupUrl: 'https://groups.google.com/g/betakilit-qa-01',
            ),
          ),
          themeMode: mode,
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Play Store hesabımı biliyorum'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Devam'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Devam'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('DiscoverScreen Uygulamanı ekle row opens AddAppScreen',
      (tester) async {
    final state = await _makeState();

    await tester.pumpWidget(
      _wrap(
        state,
        const Scaffold(body: DiscoverScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final addRow = find.text('Uygulamanı ekle');
    expect(addRow, findsOneWidget);

    await tester.tap(addRow);
    await tester.pumpAndSettle();

    expect(find.byType(AddAppScreen), findsOneWidget);
  });
}
