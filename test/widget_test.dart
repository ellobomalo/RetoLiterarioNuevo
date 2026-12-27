import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reto_literario/main.dart';
import 'package:reto_literario/models/book_collection.dart';
import 'package:reto_literario/services/progress_service.dart';
import 'package:reto_literario/services/quiz_repository.dart';
import 'package:reto_literario/services/sound_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<RetoLiterarioApp> buildTestApp({
    NoopSoundController? soundController,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final progressService = ProgressService.fromPrefs(prefs);
    return RetoLiterarioApp(
      progressService: progressService,
      repository: QuizRepository(),
      soundController: soundController ?? NoopSoundController(),
    );
  }

  Future<void> advancePastIntro(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pumpAndSettle();
  }

  testWidgets('Brief intro auto-advances to the game options hub', (
    WidgetTester tester,
  ) async {
    final app = await buildTestApp();
    await tester.pumpWidget(app);

    // Intro screen is initially visible.
    expect(find.text('Reto Literario'), findsOneWidget);
    expect(find.text('Una biblioteca de desafíos'), findsOneWidget);
    expect(find.text('Elige tu colección'), findsNothing);

    // After ~1.6s it transitions directly into the game options.
    await advancePastIntro(tester);

    expect(find.text('Elige tu colección'), findsOneWidget);
    expect(find.text('Literatura Universal'), findsOneWidget);
    expect(find.text('Literatura Latinoamericana'), findsOneWidget);
    expect(find.text('Literatura Argentina'), findsOneWidget);
    expect(find.text('Puntaje'), findsOneWidget);
    expect(find.text('Reglas'), findsOneWidget);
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

  testWidgets('Selecting a collection starts quiz with 3 options and 5 tomos', (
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
    expect(find.text('Errores: 0/5'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    expect(find.text('C'), findsOneWidget);

    // Exactly 3 author option buttons should be rendered.
    final buttons = tester
        .widgetList<OutlinedButton>(find.byType(OutlinedButton))
        .toList();
    expect(buttons.length, 3);

    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();

    expect(find.text('Siguiente pregunta'), findsOneWidget);
    expect(sound.correctCount + sound.incorrectCount, 1);
  });

  testWidgets('Rules and score dialogs open from game options hub', (
    WidgetTester tester,
  ) async {
    final app = await buildTestApp();
    await tester.pumpWidget(app);
    await advancePastIntro(tester);

    await tester.ensureVisible(find.text('Reglas'));
    await tester.tap(find.text('Reglas'));
    await tester.pumpAndSettle();
    expect(find.text('Reglas del Reto'), findsOneWidget);
    expect(find.text('Entendido'), findsOneWidget);

    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Puntaje'));
    await tester.tap(find.text('Puntaje'));
    await tester.pumpAndSettle();
    expect(find.text('Puntaje General'), findsOneWidget);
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
  });
}
