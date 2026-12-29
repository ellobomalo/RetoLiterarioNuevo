import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reto_literario/main.dart';
import 'package:reto_literario/models/book_collection.dart';
import 'package:reto_literario/screens/settings_screen.dart';
import 'package:reto_literario/services/progress_service.dart';
import 'package:reto_literario/services/quiz_repository.dart';
import 'package:reto_literario/services/share_service.dart';
import 'package:reto_literario/services/sound_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<RetoLiterarioApp> buildTestApp({
    NoopSoundController? soundController,
    NoopShareService? shareService,
    Future<String> Function()? versionLoader,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final progressService = ProgressService.fromPrefs(prefs);
    return RetoLiterarioApp(
      progressService: progressService,
      repository: QuizRepository(),
      soundController: soundController ?? NoopSoundController(),
      shareService: shareService ?? NoopShareService(),
      versionLoader: versionLoader ?? () async => '1.0.0 (1)',
    );
  }

  Future<void> advancePastIntro(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 3600));
    await tester.pumpAndSettle();
  }

  testWidgets('Intro stays at least 3.2s and auto-advances to non-scrollable hub', (
    WidgetTester tester,
  ) async {
    final app = await buildTestApp();
    await tester.pumpWidget(app);

    // Intro screen is visible initially.
    expect(find.text('Reto Literario'), findsOneWidget);
    expect(find.text('Una biblioteca de desafíos'), findsOneWidget);
    expect(find.text('Elige tu colección'), findsNothing);

    // Still on intro after the previous 1.6s duration.
    await tester.pump(const Duration(milliseconds: 1700));
    expect(find.text('Elige tu colección'), findsNothing);

    // Auto-advances after 3.5s.
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();

    expect(find.text('Elige tu colección'), findsOneWidget);
    expect(find.text('Literatura Universal'), findsOneWidget);
    expect(find.text('Literatura Latinoamericana'), findsOneWidget);
    expect(find.text('Literatura Argentina'), findsOneWidget);
    expect(find.text('Puntaje'), findsOneWidget);
    expect(find.text('Reglas'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);

    // Verify no vertical scroll container exists on PresentationScreen.
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(find.byType(Scrollable), findsNothing);

    // Verify settings gear icon replaced the sound icon in the AppBar.
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
    expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
  });

  testWidgets('Hub fits cleanly on a narrow phone viewport without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final app = await buildTestApp();
    await tester.pumpWidget(app);
    await advancePastIntro(tester);

    expect(find.text('Elige tu colección'), findsOneWidget);
    expect(find.byType(Scrollable), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hub with started collections and last-tomo banner does not overflow at desktop height', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 680);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final prefs = await SharedPreferences.getInstance();
    final service = ProgressService.fromPrefs(prefs);
    await service.saveGlobalErrors(21);
    for (final c in LiteraryCollection.all) {
      await service.saveProgress(
        CollectionProgress(
          collectionId: c.id,
          score: 5,
          totalErrors: 7,
          errorsInTomo: 1,
          tomos: 1,
          currentIndex: 12,
          totalQuestions: 20,
          questionOrder: List.generate(20, (i) => i),
        ),
      );
    }

    final app = RetoLiterarioApp(
      progressService: service,
      repository: QuizRepository(),
      soundController: NoopSoundController(),
      shareService: NoopShareService(),
      versionLoader: () async => '1.0.0 (1)',
    );
    await tester.pumpWidget(app);
    await advancePastIntro(tester);

    expect(find.text('Elige tu colección'), findsOneWidget);
    expect(find.text('Último tomo · 4 errores restantes'), findsOneWidget);
    expect(find.byType(Scrollable), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tapping the intro skips straight to the game options', (
    WidgetTester tester,
  ) async {
    final app = await buildTestApp();
    await tester.pumpWidget(app);
    await tester.pump(const Duration(milliseconds: 150));

    await tester.tap(find.text('Reto Literario'));
    await tester.pumpAndSettle();

    expect(find.text('Elige tu colección'), findsOneWidget);
  });

  testWidgets('Selecting a collection starts quiz with global 25-error counter', (
    WidgetTester tester,
  ) async {
    final sound = NoopSoundController();
    final app = await buildTestApp(soundController: sound);
    await tester.pumpWidget(app);
    await advancePastIntro(tester);

    await tester.tap(find.text('Literatura Argentina'));
    await tester.pumpAndSettle();

    expect(find.text('Pregunta 1 de 20'), findsOneWidget);
    expect(find.text('Puntaje: 0'), findsOneWidget);
    expect(find.text('Errores: 0/25'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
    expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    expect(find.text('C'), findsOneWidget);

    final buttons = tester
        .widgetList<OutlinedButton>(find.byType(OutlinedButton))
        .toList();
    expect(buttons.length, 3);

    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();

    expect(find.text('Siguiente pregunta'), findsOneWidget);
    expect(sound.correctCount + sound.incorrectCount, 1);
  });

  testWidgets('Settings screen toggles sound, shows dynamic version, shares and clears history', (
    WidgetTester tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final service = ProgressService.fromPrefs(prefs);
    await service.addHistoryEntry(
      GameHistoryEntry(
        id: '1',
        playedAtIso: '2026-12-28T12:00:00.000',
        score: 48,
        totalErrors: 12,
        completedCollections: 3,
        totalCollections: 3,
        tomosRemaining: 3,
        isVictory: true,
      ),
    );

    final sound = NoopSoundController();
    final share = NoopShareService();

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          progressService: service,
          soundController: sound,
          shareService: share,
          versionLoader: () async => '2.3.4 (42)',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Dynamic version read from loader.
    await tester.scrollUntilVisible(
      find.text('Reto Literario · Versión 2.3.4 (42)'),
      200,
    );
    expect(find.text('Reto Literario · Versión 2.3.4 (42)'), findsOneWidget);
    expect(find.text(SettingsScreen.contactEmail), findsOneWidget);

    // Toggle sound off.
    await tester.scrollUntilVisible(find.byType(Switch), -200);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(sound.isMuted, isTrue);
    expect(service.isSoundEnabled, isFalse);

    // History entry visible and shareable.
    expect(find.text('48 pts'), findsOneWidget);
    await tester.tap(find.text('Compartir'));
    await tester.pumpAndSettle();
    expect(share.sharedTexts.length, 1);
    expect(share.sharedTexts.first, contains('48 pts'));

    // Clear history with confirmation.
    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();
    expect(find.text('Borrar historial'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Borrar'));
    await tester.pumpAndSettle();
    expect(service.loadHistory(), isEmpty);
  });

  testWidgets('Rules and score dialogs open from game options hub', (
    WidgetTester tester,
  ) async {
    final app = await buildTestApp();
    await tester.pumpWidget(app);
    await advancePastIntro(tester);

    await tester.tap(find.text('Reglas'));
    await tester.pumpAndSettle();
    expect(find.text('Reglas del Reto'), findsOneWidget);
    expect(find.text('5 Tomos globales · máx. 25 errores'), findsOneWidget);
    expect(find.text('Entendido'), findsOneWidget);

    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Puntaje'));
    await tester.pumpAndSettle();
    expect(find.text('Puntaje General'), findsOneWidget);
  });

  test('GlobalTomosRules enforces 1 tomo lost every 5 errors up to 25 max', () {
    expect(GlobalTomosRules.tomosRemainingForErrors(0), 5);
    expect(GlobalTomosRules.errorsInCurrentTomo(0), 0);

    expect(GlobalTomosRules.tomosRemainingForErrors(4), 5);
    expect(GlobalTomosRules.errorsInCurrentTomo(4), 4);

    expect(GlobalTomosRules.tomosRemainingForErrors(5), 4);
    expect(GlobalTomosRules.errorsInCurrentTomo(5), 0);

    expect(GlobalTomosRules.tomosRemainingForErrors(10), 3);
    expect(GlobalTomosRules.tomosRemainingForErrors(15), 2);
    expect(GlobalTomosRules.tomosRemainingForErrors(19), 2);
    expect(GlobalTomosRules.isLastTomo(19), isFalse);

    expect(GlobalTomosRules.tomosRemainingForErrors(20), 1);
    expect(GlobalTomosRules.isLastTomo(20), isTrue);
    expect(GlobalTomosRules.isGameOver(20), isFalse);

    expect(GlobalTomosRules.tomosRemainingForErrors(24), 1);
    expect(GlobalTomosRules.isLastTomo(24), isTrue);
    expect(GlobalTomosRules.isGameOver(24), isFalse);

    expect(GlobalTomosRules.tomosRemainingForErrors(25), 0);
    expect(GlobalTomosRules.errorsInCurrentTomo(25), 5);
    expect(GlobalTomosRules.isGameOver(25), isTrue);
  });

  test('ProgressService persists history capped at last 10 entries newest-first', () async {
    final prefs = await SharedPreferences.getInstance();
    final service = ProgressService.fromPrefs(prefs);

    for (var i = 1; i <= 13; i++) {
      await service.addHistoryEntry(
        GameHistoryEntry(
          id: '$i',
          playedAtIso: '2026-12-28T10:${i.toString().padLeft(2, '0')}:00.000',
          score: i * 3,
          totalErrors: i,
          completedCollections: 3,
          totalCollections: 3,
          tomosRemaining: 3,
          isVictory: true,
        ),
      );
    }

    final history = service.loadHistory();
    expect(history.length, 10);
    expect(history.first.id, '13');
    expect(history.last.id, '4');
  });

  test('buildQuizQuestions creates 3 unique options including correct author', () {
    const entries = [
      BookEntry(titulo: 'Obra 1', autor: 'Autor 1'),
      BookEntry(titulo: 'Obra 2', autor: 'Autor 2'),
      BookEntry(titulo: 'Obra 3', autor: 'Autor 3'),
      BookEntry(titulo: 'Obra 4', autor: 'Autor 4'),
    ];

    final questions = buildQuizQuestions(entries, optionCount: 3);

    expect(questions.length, 4);
    for (final q in questions) {
      expect(q.options.length, 3);
      expect(q.options.toSet().length, 3);
      expect(q.options, contains(q.correctAutor));
    }
  });

  test('ProgressService persists progress and detects global victory', () async {
    final prefs = await SharedPreferences.getInstance();
    final service = ProgressService.fromPrefs(prefs);

    for (final collection in LiteraryCollection.all) {
      final p = CollectionProgress(
        collectionId: collection.id,
        score: 18,
        totalErrors: 2,
        errorsInTomo: 2,
        tomos: 5,
        currentIndex: 20,
        totalQuestions: 20,
        questionOrder: List.generate(20, (i) => i),
      );
      await service.saveProgress(p);
    }

    final loaded = service.loadAllProgress(LiteraryCollection.all);
    expect(loaded.length, 3);
    expect(service.isGlobalVictory(LiteraryCollection.all, loaded), isTrue);
    expect(service.loadGlobalErrors(LiteraryCollection.all), 6);
    expect(service.loadGlobalTomos(LiteraryCollection.all), 4);
  });
}
