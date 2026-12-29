import 'package:material_ui/material_ui.dart';

import '../models/book_collection.dart';
import '../services/progress_service.dart';
import '../services/quiz_repository.dart';
import '../services/share_service.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/library_widgets.dart';
import 'settings_screen.dart';

/// Trivia reading desk screen for a single [LiteraryCollection]:
/// 3 author choices (A/B/C), 5 global leather-bound Tomos shared across all
/// collections (1 tomo lost every 5 errors, max 25 errors total),
/// aged-parchment question card, and clear non-color-only feedback.
class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.collection,
    required this.progressService,
    required this.repository,
    required this.soundController,
    this.shareService = const AppShareService(),
    this.versionLoader,
  });

  final LiteraryCollection collection;
  final ProgressService progressService;
  final QuizRepository repository;
  final SoundController soundController;
  final ShareService shareService;
  final Future<String> Function()? versionLoader;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cardPulseController;
  late final Animation<double> _cardScaleAnimation;

  List<BookEntry> _entries = const [];
  CollectionProgress? _progress;
  QuizQuestion? _currentQuestion;
  int _displayedQuestionNumber = 1;
  int _globalErrors = 0;
  String? _selectedOption;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _cardPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _cardScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.035), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.035, end: 1.0), weight: 55),
    ]).animate(
      CurvedAnimation(parent: _cardPulseController, curve: Curves.easeInOut),
    );
    _loadCollectionAndProgress();
  }

  @override
  void dispose() {
    _cardPulseController.dispose();
    super.dispose();
  }

  Future<void> _loadCollectionAndProgress() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final entries = await widget.repository.loadCollection(widget.collection);
      var globalErrors = widget.progressService.loadGlobalErrors(
        LiteraryCollection.all,
      );
      if (GlobalTomosRules.isGameOver(globalErrors)) {
        globalErrors = 0;
        await widget.progressService.saveGlobalErrors(0);
      }

      var saved = widget.progressService.loadProgress(widget.collection.id);
      if (saved == null ||
          saved.questionOrder.length != entries.length ||
          saved.totalQuestions != entries.length ||
          saved.isCompleted) {
        saved = CollectionProgress.initial(
          collectionId: widget.collection.id,
          totalQuestions: entries.length,
          questionOrder: generateShuffledOrder(entries.length),
          globalTomos: GlobalTomosRules.tomosRemainingForErrors(globalErrors),
          globalErrorsInTomo:
              GlobalTomosRules.errorsInCurrentTomo(globalErrors),
        );
        await widget.progressService.saveProgress(saved);
      } else {
        // Keep legacy fields synchronized with global tomos count.
        final syncedTomos =
            GlobalTomosRules.tomosRemainingForErrors(globalErrors);
        final syncedErrorsInTomo =
            GlobalTomosRules.errorsInCurrentTomo(globalErrors);
        if (saved.tomos != syncedTomos ||
            saved.errorsInTomo != syncedErrorsInTomo) {
          saved = saved.copyWith(
            tomos: syncedTomos,
            errorsInTomo: syncedErrorsInTomo,
          );
          await widget.progressService.saveProgress(saved);
        }
      }

      final question = _buildQuestionAt(entries, saved, saved.currentIndex);
      if (!mounted) return;

      setState(() {
        _entries = entries;
        _progress = saved;
        _globalErrors = globalErrors;
        _currentQuestion = question;
        _displayedQuestionNumber = saved!.currentIndex + 1;
        _selectedOption = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'No se pudo cargar la colección: $error';
        _isLoading = false;
      });
    }
  }

  QuizQuestion _buildQuestionAt(
    List<BookEntry> entries,
    CollectionProgress progress,
    int index,
  ) {
    final entryIdx = progress.questionOrder[index];
    return buildQuestionForEntry(entries, entryIdx, optionCount: 3);
  }

  Future<void> _openSettings() async {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) => SettingsScreen(
          progressService: widget.progressService,
          soundController: widget.soundController,
          shareService: widget.shareService,
          versionLoader: widget.versionLoader,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {});
  }

  ({int totalScore, int completedCollections}) _computeGlobalTotals() {
    final allProgress = widget.progressService.loadAllProgress(
      LiteraryCollection.all,
    );
    var totalScore = 0;
    var completedCollections = 0;
    for (final c in LiteraryCollection.all) {
      final p = allProgress[c.id];
      if (p != null) {
        totalScore += p.score;
        if (p.isCompleted) completedCollections++;
      }
    }
    return (
      totalScore: totalScore,
      completedCollections: completedCollections,
    );
  }

  Future<void> _recordRunToHistory({
    required bool isVictory,
    required int totalScore,
    required int completedCollections,
    required int globalErrors,
  }) async {
    final entry = GameHistoryEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      playedAtIso: DateTime.now().toIso8601String(),
      score: totalScore,
      totalErrors: globalErrors,
      completedCollections: completedCollections,
      totalCollections: LiteraryCollection.all.length,
      tomosRemaining: GlobalTomosRules.tomosRemainingForErrors(globalErrors),
      isVictory: isVictory,
    );
    await widget.progressService.addHistoryEntry(entry);
  }

  Future<void> _shareResult({
    required BuildContext buttonContext,
    required int score,
    required int totalErrors,
    required int completedCollections,
    required int tomosRemaining,
    required bool isVictory,
  }) async {
    final text = formatGameResultShareText(
      score: score,
      totalErrors: totalErrors,
      completedCollections: completedCollections,
      totalCollections: LiteraryCollection.all.length,
      tomosRemaining: tomosRemaining,
      isVictory: isVictory,
    );
    try {
      await widget.shareService.shareText(
        text,
        subject: 'Mi resultado en Reto Literario',
        context: buttonContext,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: LibraryColors.walnutElevated,
          content: Text(
            'No se pudo abrir el menú para compartir.',
            style: TextStyle(color: LibraryColors.creamLight),
          ),
        ),
      );
    }
  }

  Future<void> _selectOption(String option) async {
    final question = _currentQuestion;
    final progress = _progress;
    if (_selectedOption != null || question == null || progress == null) {
      return;
    }

    final isCorrect = option == question.correctAutor;
    final prevTomos = GlobalTomosRules.tomosRemainingForErrors(_globalErrors);
    var nextScore = progress.score;
    var nextCollectionErrors = progress.totalErrors;
    var nextGlobalErrors = _globalErrors;

    if (isCorrect) {
      nextScore++;
    } else {
      nextCollectionErrors++;
      nextGlobalErrors =
          (nextGlobalErrors + 1).clamp(0, GlobalTomosRules.maxTotalErrors);
    }

    final nextTomos =
        GlobalTomosRules.tomosRemainingForErrors(nextGlobalErrors);
    final nextErrorsInTomo =
        GlobalTomosRules.errorsInCurrentTomo(nextGlobalErrors);
    final lostTomoNow = nextTomos < prevTomos;
    final isNowGameOver = GlobalTomosRules.isGameOver(nextGlobalErrors);

    final nextIndex =
        isNowGameOver ? progress.currentIndex : progress.currentIndex + 1;

    final updated = progress.copyWith(
      score: nextScore,
      totalErrors: nextCollectionErrors,
      errorsInTomo: nextErrorsInTomo,
      tomos: nextTomos,
      currentIndex: nextIndex,
    );

    setState(() {
      _selectedOption = option;
      _progress = updated;
      _globalErrors = nextGlobalErrors;
    });

    await widget.progressService.saveProgress(updated);
    await widget.progressService.saveGlobalErrors(nextGlobalErrors);

    if (isCorrect) {
      if (!mounted || !MediaQuery.disableAnimationsOf(context)) {
        _cardPulseController.forward(from: 0);
      }
      await widget.soundController.playCorrect();
      return;
    }

    if (isNowGameOver) {
      final totals = _computeGlobalTotals();
      await _recordRunToHistory(
        isVictory: false,
        totalScore: totals.totalScore,
        completedCollections: totals.completedCollections,
        globalErrors: nextGlobalErrors,
      );
      await widget.soundController.playIncorrect();
      if (mounted) {
        await _showGameOverDialog(
          totalScore: totals.totalScore,
          completedCollections: totals.completedCollections,
          globalErrors: nextGlobalErrors,
        );
      }
      return;
    }

    if (lostTomoNow && nextTomos == 1) {
      await widget.soundController.playLastTomoWarning();
      if (mounted) {
        await _showLastTomoWarningDialog(nextGlobalErrors);
      }
      return;
    }

    await widget.soundController.playIncorrect();
  }

  Future<void> _nextQuestion() async {
    final progress = _progress;
    if (_selectedOption == null || progress == null) return;

    if (progress.isCompleted) {
      await widget.soundController.playApplause();
      if (!mounted) return;
      final allProgress = widget.progressService.loadAllProgress(
        LiteraryCollection.all,
      );
      final totals = _computeGlobalTotals();
      if (widget.progressService.isGlobalVictory(
        LiteraryCollection.all,
        allProgress,
      )) {
        await _recordRunToHistory(
          isVictory: true,
          totalScore: totals.totalScore,
          completedCollections: totals.completedCollections,
          globalErrors: _globalErrors,
        );
        if (!mounted) return;
        await _showGlobalVictoryDialog(
          totalScore: totals.totalScore,
          globalErrors: _globalErrors,
        );
      } else {
        await _showCollectionCompletedDialog(
          progress,
          totalScore: totals.totalScore,
          completedCollections: totals.completedCollections,
          globalErrors: _globalErrors,
        );
      }
      return;
    }

    final nextQuestion = _buildQuestionAt(
      _entries,
      progress,
      progress.currentIndex,
    );
    setState(() {
      _currentQuestion = nextQuestion;
      _displayedQuestionNumber = progress.currentIndex + 1;
      _selectedOption = null;
    });
  }

  Future<void> _startNewGlobalGame() async {
    await widget.progressService.clearAllProgress(LiteraryCollection.all);
    await _loadCollectionAndProgress();
  }

  Future<void> _showLastTomoWarningDialog(int globalErrors) {
    final remaining = GlobalTomosRules.maxTotalErrors - globalErrors;
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            TomoIcon(active: true, isWarning: true, width: 22, height: 28),
            SizedBox(width: 10),
            Expanded(child: Text('¡Último Tomo!')),
          ],
        ),
        content: Text(
          'Solo te queda 1 tomo para toda la partida '
          '($globalErrors/${GlobalTomosRules.maxTotalErrors} errores).\n'
          'Con $remaining errores más finalizará la partida.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showGameOverDialog({
    required int totalScore,
    required int completedCollections,
    required int globalErrors,
  }) {
    final totalCollections = LiteraryCollection.all.length;
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(
              Icons.auto_stories_outlined,
              color: LibraryColors.terracottaLight,
            ),
            SizedBox(width: 10),
            Expanded(child: Text('Te quedaste sin tomos')),
          ],
        ),
        content: Text(
          'Has alcanzado el límite de $globalErrors/${GlobalTomosRules.maxTotalErrors} errores en la partida.\n\n'
          'Puntaje total: $totalScore pts\n'
          'Colecciones completadas: $completedCollections/$totalCollections\n\n'
          'Tu resultado quedó guardado en el historial.',
        ),
        actionsAlignment: MainAxisAlignment.end,
        actionsOverflowAlignment: OverflowBarAlignment.end,
        actions: [
          Builder(
            builder: (btnCtx) => OutlinedButton.icon(
              onPressed: () => _shareResult(
                buttonContext: btnCtx,
                score: totalScore,
                totalErrors: globalErrors,
                completedCollections: completedCollections,
                tomosRemaining: 0,
                isVictory: false,
              ),
              icon: const Icon(
                Icons.share_rounded,
                size: 18,
                color: LibraryColors.brassGold,
              ),
              label: const Text('Compartir'),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Volver al inicio'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _startNewGlobalGame();
            },
            child: const Text('Nueva partida'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCollectionCompletedDialog(
    CollectionProgress progress, {
    required int totalScore,
    required int completedCollections,
    required int globalErrors,
  }) {
    final tomosRemaining =
        GlobalTomosRules.tomosRemainingForErrors(globalErrors);
    final totalCollections = LiteraryCollection.all.length;
    final remaining = totalCollections - completedCollections;

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(
              Icons.workspace_premium_rounded,
              color: LibraryColors.brassGold,
              size: 28,
            ),
            SizedBox(width: 10),
            Expanded(child: Text('¡Colección completada!')),
          ],
        ),
        content: Text(
          'Completaste "${widget.collection.title}" (${progress.score}/${progress.totalQuestions} pts).\n\n'
          'Avance global: $completedCollections/$totalCollections colecciones\n'
          'Puntaje total: $totalScore pts\n'
          'Errores acumulados: $globalErrors/${GlobalTomosRules.maxTotalErrors}\n'
          'Tomos restantes: $tomosRemaining/${GlobalTomosRules.maxTomos}\n\n'
          'Te ${remaining == 1 ? "falta 1 colección" : "faltan $remaining colecciones"} para completar el reto.',
        ),
        actions: [
          Builder(
            builder: (btnCtx) => OutlinedButton.icon(
              onPressed: () => _shareResult(
                buttonContext: btnCtx,
                score: totalScore,
                totalErrors: globalErrors,
                completedCollections: completedCollections,
                tomosRemaining: tomosRemaining,
                isVictory: false,
              ),
              icon: const Icon(
                Icons.share_rounded,
                size: 18,
                color: LibraryColors.brassGold,
              ),
              label: const Text('Compartir'),
            ),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Elegir otra colección'),
          ),
        ],
      ),
    );
  }

  Future<void> _showGlobalVictoryDialog({
    required int totalScore,
    required int globalErrors,
  }) {
    final tomosRemaining =
        GlobalTomosRules.tomosRemainingForErrors(globalErrors);
    final totalCollections = LiteraryCollection.all.length;

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(
              Icons.emoji_events_rounded,
              color: LibraryColors.sconceGlow,
              size: 28,
            ),
            SizedBox(width: 10),
            Expanded(child: Text('¡Victoria Total!')),
          ],
        ),
        content: Text(
          '¡Felicitaciones! Completaste las $totalCollections colecciones de Reto Literario.\n\n'
          'Puntaje total: $totalScore pts\n'
          'Errores acumulados: $globalErrors/${GlobalTomosRules.maxTotalErrors}\n'
          'Tomos restantes: $tomosRemaining/${GlobalTomosRules.maxTomos}\n\n'
          'Tu resultado quedó guardado en el historial.',
        ),
        actions: [
          Builder(
            builder: (btnCtx) => OutlinedButton.icon(
              onPressed: () => _shareResult(
                buttonContext: btnCtx,
                score: totalScore,
                totalErrors: globalErrors,
                completedCollections: totalCollections,
                tomosRemaining: tomosRemaining,
                isVictory: true,
              ),
              icon: const Icon(
                Icons.share_rounded,
                size: 18,
                color: LibraryColors.brassGold,
              ),
              label: const Text('Compartir'),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _startNewGlobalGame();
            },
            child: const Text('Nueva partida'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Volver al inicio'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.collection.title),
        actions: [
          IconButton(
            tooltip: 'Configuración',
            onPressed: _openSettings,
            icon: const Icon(
              Icons.settings_rounded,
              color: LibraryColors.sconceGlow,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: LibraryBackdrop(
        scrimStrength: 0.78,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                LibraryMetrics.pagePadding,
                8,
                LibraryMetrics.pagePadding,
                24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: LibraryMetrics.maxContentWidth,
                ),
                child: _buildBody(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const LibraryPanel(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: LibraryColors.brassGold),
            SizedBox(height: 16),
            Text(
              'Abriendo colección...',
              style: TextStyle(color: LibraryColors.parchment),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return LibraryPanel(
        padding: const EdgeInsets.all(24),
        borderColor: LibraryColors.terracotta.withValues(alpha: 0.55),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 46,
              color: LibraryColors.terracottaLight,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: LibraryColors.creamLight),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _loadCollectionAndProgress,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    final progress = _progress!;
    final question = _currentQuestion!;
    final total = progress.totalQuestions;
    final hasAnswered = _selectedOption != null;
    final isLastQuestion = progress.isCompleted;
    final isAnswerCorrect = _selectedOption == question.correctAutor;
    final isGlobalGameOver = GlobalTomosRules.isGameOver(_globalErrors);
    final tomosRemaining =
        GlobalTomosRules.tomosRemainingForErrors(_globalErrors);
    final errorsInTomo = GlobalTomosRules.errorsInCurrentTomo(_globalErrors);
    final textTheme = Theme.of(context).textTheme;
    const optionLetters = ['A', 'B', 'C'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Status row: question position + live score chip.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pregunta $_displayedQuestionNumber de $total',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: LibraryColors.creamLight,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: LibraryColors.walnutElevated.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(LibraryMetrics.chipRadius),
                border: Border.all(
                  color: LibraryColors.brassGold.withValues(alpha: 0.42),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: LibraryColors.sconceGlow,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Puntaje: ${progress.score}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: LibraryColors.creamLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: _displayedQuestionNumber / total,
            minHeight: 7,
            backgroundColor: LibraryColors.espressoDeep.withValues(alpha: 0.72),
            valueColor:
                const AlwaysStoppedAnimation<Color>(LibraryColors.brassGold),
          ),
        ),
        const SizedBox(height: 14),

        // Global Tomos shelf bar with visual error pips and discreet 1-tomo notice.
        _TomosBar(
          tomosRemaining: tomosRemaining,
          errorsInTomo: errorsInTomo,
          globalErrors: _globalErrors,
        ),
        const SizedBox(height: 18),

        // Warm aged-parchment "ficha de biblioteca" card (>13:1 contrast).
        ScaleTransition(
          scale: _cardScaleAnimation,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: LibraryColors.parchment,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: LibraryColors.brassGold.withValues(alpha: 0.7),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: LibraryColors.cognacLeather.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_stories_rounded,
                        size: 16,
                        color: LibraryColors.cognacLeather,
                      ),
                      SizedBox(width: 6),
                      Text(
                        '¿QUIÉN ESCRIBIÓ ESTA OBRA?',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: LibraryColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const GildedRule(
                    width: 110,
                    color: LibraryColors.antiqueGold,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '«${question.titulo}»',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontFamily: 'Lora',
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      color: LibraryColors.inkDark,
                      height: 1.28,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 3 Author option buttons (A, B, C) with clear state & >=56dp target.
        ...List.generate(question.options.length, (i) {
          final option = question.options[i];
          final letter = i < optionLetters.length ? optionLetters[i] : '${i + 1}';
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _OptionButton(
              letter: letter,
              label: option,
              isSelected: _selectedOption == option,
              isCorrect: option == question.correctAutor,
              hasAnswered: hasAnswered,
              onPressed: hasAnswered ? null : () => _selectOption(option),
            ),
          );
        }),

        // Feedback banner + primary advance button.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: (hasAnswered && !isGlobalGameOver)
              ? Column(
                  key: const ValueKey('feedback'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 4),
                    _FeedbackBanner(
                      isCorrect: isAnswerCorrect,
                      correctAnswer: question.correctAutor,
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _nextQuestion,
                      icon: Icon(
                        isLastQuestion
                            ? Icons.flag_rounded
                            : Icons.arrow_forward_rounded,
                      ),
                      label: Text(
                        isLastQuestion
                            ? 'Finalizar colección'
                            : 'Siguiente pregunta',
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ],
                )
              : const SizedBox.shrink(key: ValueKey('empty')),
        ),
      ],
    );
  }
}

class _TomosBar extends StatelessWidget {
  const _TomosBar({
    required this.tomosRemaining,
    required this.errorsInTomo,
    required this.globalErrors,
  });

  final int tomosRemaining;
  final int errorsInTomo;
  final int globalErrors;

  @override
  Widget build(BuildContext context) {
    final isLastTomo = tomosRemaining == 1;
    final isDanger = errorsInTomo >= 4 || isLastTomo || tomosRemaining == 0;
    final errorsLeft =
        (GlobalTomosRules.maxTotalErrors - globalErrors).clamp(0, 25);

    return Semantics(
      label:
          'Te quedan $tomosRemaining de ${GlobalTomosRules.maxTomos} tomos globales. '
          'Errores acumulados: $globalErrors de ${GlobalTomosRules.maxTotalErrors}.',
      child: LibraryPanel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        backgroundColor: LibraryColors.mahoganyDark.withValues(alpha: 0.84),
        borderColor: isDanger
            ? LibraryColors.terracotta.withValues(alpha: 0.65)
            : LibraryColors.brassGold.withValues(alpha: 0.24),
        borderRadius: 14,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                // 5 miniature leather-bound Tomos (global lives).
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(GlobalTomosRules.maxTomos, (index) {
                    final active = index < tomosRemaining;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: TomoIcon(
                        active: active,
                        isWarning: active && isLastTomo,
                        width: 21,
                        height: 27,
                      ),
                    );
                  }),
                ),
                const Spacer(),
                // Global error counter + 5-pip meter for the active tomo.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Errores: $globalErrors/${GlobalTomosRules.maxTotalErrors}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isDanger
                            ? LibraryColors.terracottaLight
                            : LibraryColors.parchmentSoft,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        GlobalTomosRules.errorsPerTomo,
                        (idx) {
                          final filled = idx < errorsInTomo;
                          return Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filled
                                  ? (isDanger
                                      ? LibraryColors.terracottaLight
                                      : LibraryColors.terracotta)
                                  : LibraryColors.espressoDeep
                                      .withValues(alpha: 0.65),
                              border: Border.all(
                                color: filled
                                    ? LibraryColors.terracottaLight
                                    : LibraryColors.woodBorder,
                                width: 1,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (isLastTomo) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF4F2014).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: LibraryColors.terracottaLight.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 14,
                      color: LibraryColors.terracottaLight,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Último tomo · te ${errorsLeft == 1 ? "queda 1 error" : "quedan $errorsLeft errores"}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: LibraryColors.creamLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.letter,
    required this.label,
    required this.isSelected,
    required this.isCorrect,
    required this.hasAnswered,
    required this.onPressed,
  });

  final String letter;
  final String label;
  final bool isSelected;
  final bool isCorrect;
  final bool hasAnswered;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    Color backgroundColor = LibraryColors.walnutSurface.withValues(alpha: 0.88);
    Color foregroundColor = LibraryColors.creamLight;
    Color borderColor = LibraryColors.brassGold.withValues(alpha: 0.34);
    Color badgeBg = LibraryColors.saddleBrown.withValues(alpha: 0.85);
    Color badgeFg = LibraryColors.sconceGlow;
    double borderWidth = 1.1;
    double opacity = 1.0;
    IconData? trailingIcon;

    if (hasAnswered) {
      if (isCorrect) {
        backgroundColor = LibraryColors.foliageDark.withValues(alpha: 0.94);
        foregroundColor = LibraryColors.creamLight;
        borderColor = LibraryColors.foliageBright;
        badgeBg = LibraryColors.foliageBright;
        badgeFg = LibraryColors.espressoDeep;
        borderWidth = 1.8;
        trailingIcon = Icons.check_circle_rounded;
      } else if (isSelected) {
        backgroundColor = const Color(0xFF562316).withValues(alpha: 0.95);
        foregroundColor = LibraryColors.creamLight;
        borderColor = LibraryColors.terracottaLight;
        badgeBg = LibraryColors.terracottaLight;
        badgeFg = LibraryColors.espressoDeep;
        borderWidth = 1.8;
        trailingIcon = Icons.cancel_rounded;
      } else {
        opacity = 0.48;
      }
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: opacity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: backgroundColor,
          disabledBackgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          disabledForegroundColor: foregroundColor,
          side: BorderSide(color: borderColor, width: borderWidth),
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
                border: Border.all(
                  color: borderColor.withValues(alpha: 0.65),
                  width: 1,
                ),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: badgeFg,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 10),
              Icon(trailingIcon, color: borderColor, size: 22),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.isCorrect,
    required this.correctAnswer,
  });

  final bool isCorrect;
  final String correctAnswer;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isCorrect
        ? LibraryColors.foliageDark.withValues(alpha: 0.92)
        : const Color(0xFF4F2014).withValues(alpha: 0.92);
    final borderColor = isCorrect
        ? LibraryColors.foliageBright.withValues(alpha: 0.72)
        : LibraryColors.terracottaLight.withValues(alpha: 0.72);
    final icon = isCorrect
        ? Icons.check_circle_outline_rounded
        : Icons.info_outline_rounded;
    final text = isCorrect
        ? '¡Correcto! Sumaste 1 punto.'
        : 'Incorrecto. El autor correcto es $correctAnswer.';

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(color: borderColor, width: 1.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: borderColor, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  color: LibraryColors.creamLight,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
