import 'package:material_ui/material_ui.dart';

import '../models/book_collection.dart';
import '../services/progress_service.dart';
import '../services/quiz_repository.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/library_widgets.dart';
import 'quiz_screen.dart';

/// Main game hub reached right after the brief [IntroScreen].
/// Keeps all three literary collections immediately visible above the fold
/// within a serene private-library aesthetic inspired by the reference photo.
class PresentationScreen extends StatefulWidget {
  const PresentationScreen({
    super.key,
    required this.progressService,
    required this.repository,
    required this.soundController,
  });

  final ProgressService progressService;
  final QuizRepository repository;
  final SoundController soundController;

  @override
  State<PresentationScreen> createState() => _PresentationScreenState();
}

class _PresentationScreenState extends State<PresentationScreen> {
  Map<String, CollectionProgress> _progressMap = const {};
  late bool _soundEnabled;

  @override
  void initState() {
    super.initState();
    _soundEnabled = widget.progressService.isSoundEnabled;
    widget.soundController.isMuted = !_soundEnabled;
    _refreshProgress();
  }

  void _refreshProgress() {
    setState(() {
      _progressMap = widget.progressService.loadAllProgress(
        LiteraryCollection.all,
      );
    });
  }

  Future<void> _toggleSound() async {
    final next = !_soundEnabled;
    await widget.progressService.setSoundEnabled(next);
    widget.soundController.isMuted = !next;
    setState(() {
      _soundEnabled = next;
    });
  }

  Future<void> _openCollection(LiteraryCollection collection) async {
    final existing = _progressMap[collection.id];
    var forceRestart = false;

    if (existing != null && existing.isCompleted) {
      final replay = await showLibraryConfirmDialog(
        context,
        title: collection.title,
        message:
            'Ya completaste esta colección (${existing.score}/${existing.totalQuestions} puntos).\n'
            '¿Quieres jugarla de nuevo desde el principio?',
        confirmLabel: 'Volver a jugar',
        icon: Icons.workspace_premium_rounded,
      );
      if (!replay || !mounted) return;
      forceRestart = true;
    } else if (existing != null && existing.isGameOver) {
      final retry = await showLibraryConfirmDialog(
        context,
        title: 'Sin tomos disponibles',
        message:
            'Te quedaste sin tomos en "${collection.title}".\n'
            '¿Quieres reiniciar esta colección con 5 tomos nuevos?',
        confirmLabel: 'Reiniciar',
        icon: Icons.auto_stories_outlined,
      );
      if (!retry || !mounted) return;
      forceRestart = true;
    }

    if (forceRestart) {
      await widget.progressService.clearCollectionProgress(collection.id);
    }

    if (!mounted) return;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 280),
        pageBuilder: (_, _, _) => QuizScreen(
          collection: collection,
          progressService: widget.progressService,
          repository: widget.repository,
          soundController: widget.soundController,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
    _refreshProgress();
  }

  Future<void> _confirmResetCollection(LiteraryCollection collection) async {
    final confirmed = await showLibraryConfirmDialog(
      context,
      title: 'Reiniciar colección',
      message: '¿Quieres reiniciar tu avance en "${collection.title}"?',
      confirmLabel: 'Reiniciar',
      destructive: true,
      icon: Icons.refresh_rounded,
    );
    if (confirmed) {
      await widget.progressService.clearCollectionProgress(collection.id);
      _refreshProgress();
    }
  }

  Color _spineColorFor(String collectionId) {
    switch (collectionId) {
      case 'literatura_universal':
        return LibraryColors.brassGold;
      case 'latinoamericana':
        return LibraryColors.terracotta;
      case 'literatura_argentina':
        return LibraryColors.rugNavyLight;
      default:
        return LibraryColors.cognacLeather;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final completedCount = LiteraryCollection.all
        .where((c) => _progressMap[c.id]?.isCompleted ?? false)
        .length;
    var totalScore = 0;
    var totalAnsweredBooks = 0;
    for (final c in LiteraryCollection.all) {
      final p = _progressMap[c.id];
      if (p != null) {
        totalScore += p.score;
        totalAnsweredBooks += p.currentIndex;
      }
    }
    final hasAnyProgress = _progressMap.values.any((p) => p.hasStarted);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Reto Literario'),
        actions: [
          IconButton(
            tooltip: _soundEnabled ? 'Silenciar sonidos' : 'Activar sonidos',
            onPressed: _toggleSound,
            icon: Icon(
              _soundEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: _soundEnabled
                  ? LibraryColors.sconceGlow
                  : LibraryColors.parchmentSoft,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: LibraryBackdrop(
        scrimStrength: 0.72,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                LibraryMetrics.pagePadding,
                8,
                LibraryMetrics.pagePadding,
                20,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: LibraryMetrics.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Compact editorial heading so collections stay above the fold.
                    Column(
                      children: [
                        const SizedBox(height: 2),
                        Text(
                          'Elige tu colección',
                          textAlign: TextAlign.center,
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: LibraryColors.creamLight,
                            shadows: [
                              Shadow(
                                color: Colors.black.withValues(alpha: 0.55),
                                blurRadius: 12,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        const GildedRule(width: 130),
                        const SizedBox(height: 8),
                        Text(
                          '¿Podrás identificar al autor de cada obra?',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: LibraryColors.parchment,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // System-status overview strip (Nielsen H1).
                    LibraryPanel(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      backgroundColor:
                          LibraryColors.mahoganyDark.withValues(alpha: 0.80),
                      borderRadius: 14,
                      child: Row(
                        children: [
                          _SummaryPill(
                            icon: Icons.workspace_premium_outlined,
                            label: 'Completadas',
                            value:
                                '$completedCount/${LiteraryCollection.all.length}',
                            valueColor: completedCount ==
                                    LiteraryCollection.all.length
                                ? LibraryColors.foliageBright
                                : LibraryColors.sconceGlow,
                          ),
                          _VerticalDividerLine(),
                          _SummaryPill(
                            icon: Icons.star_rounded,
                            label: 'Puntos',
                            value: '$totalScore',
                            valueColor: LibraryColors.creamLight,
                          ),
                          _VerticalDividerLine(),
                          _SummaryPill(
                            icon: Icons.menu_book_rounded,
                            label: 'Obras leídas',
                            value: '$totalAnsweredBooks',
                            valueColor: hasAnyProgress
                                ? LibraryColors.foliageBright
                                : LibraryColors.parchmentSoft,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Primary game choices (Hick's Law: 3 clear, scannable cards).
                    ...LiteraryCollection.all.map(
                      (collection) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _CollectionCard(
                          collection: collection,
                          spineColor: _spineColorFor(collection.id),
                          progress: _progressMap[collection.id],
                          onTap: () => _openCollection(collection),
                          onReset:
                              _progressMap[collection.id]?.hasStarted == true
                                  ? () => _confirmResetCollection(collection)
                                  : null,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Secondary actions.
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => showScoreDialog(
                              context,
                              collections: LiteraryCollection.all,
                              progressMap: _progressMap,
                              onResetAll: () async {
                                await widget.progressService.clearAllProgress(
                                  LiteraryCollection.all,
                                );
                                _refreshProgress();
                              },
                            ),
                            icon: const Icon(
                              Icons.emoji_events_outlined,
                              color: LibraryColors.brassGold,
                              size: 20,
                            ),
                            label: const Text('Puntaje'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => showInstructionsDialog(context),
                            icon: const Icon(
                              Icons.help_outline_rounded,
                              color: LibraryColors.brassGold,
                              size: 20,
                            ),
                            label: const Text('Reglas'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.bookmark_added_outlined,
                          size: 14,
                          color: LibraryColors.parchmentSoft.withValues(
                            alpha: 0.72,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Tu progreso se guarda automáticamente',
                          style: textTheme.bodySmall?.copyWith(
                            color: LibraryColors.parchmentSoft.withValues(
                              alpha: 0.78,
                            ),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: LibraryColors.brassGold),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: LibraryColors.parchmentSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDividerLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: LibraryColors.brassGold.withValues(alpha: 0.2),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.collection,
    required this.spineColor,
    required this.progress,
    required this.onTap,
    this.onReset,
  });

  final LiteraryCollection collection;
  final Color spineColor;
  final CollectionProgress? progress;
  final VoidCallback onTap;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final hasStarted = p != null && p.hasStarted;
    final isCompleted = p?.isCompleted == true;
    final isGameOver = p?.isGameOver == true;
    final progressValue = (p == null || p.totalQuestions == 0)
        ? 0.0
        : (p.currentIndex / p.totalQuestions).clamp(0.0, 1.0);

    final String statusBadge;
    final String ctaLabel;
    final Color statusColor;
    final IconData leadingIcon;

    if (!hasStarted) {
      statusBadge = 'Nueva';
      ctaLabel = 'Comenzar';
      statusColor = LibraryColors.sconceGlow;
      leadingIcon = Icons.menu_book_rounded;
    } else if (isCompleted) {
      statusBadge = 'Completada';
      ctaLabel = 'Rejugar';
      statusColor = LibraryColors.foliageBright;
      leadingIcon = Icons.workspace_premium_rounded;
    } else if (isGameOver) {
      statusBadge = 'Sin tomos';
      ctaLabel = 'Reintentar';
      statusColor = LibraryColors.terracottaLight;
      leadingIcon = Icons.auto_stories_outlined;
    } else {
      statusBadge = 'En curso';
      ctaLabel = 'Continuar';
      statusColor = LibraryColors.sconceGlow;
      leadingIcon = Icons.bookmark_rounded;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(LibraryMetrics.cardRadius),
        splashColor: spineColor.withValues(alpha: 0.16),
        highlightColor: spineColor.withValues(alpha: 0.08),
        child: Ink(
          decoration: BoxDecoration(
            color: LibraryColors.walnutSurface.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(LibraryMetrics.cardRadius),
            border: Border.all(
              color: isCompleted
                  ? LibraryColors.foliageBright.withValues(alpha: 0.45)
                  : LibraryColors.brassGold.withValues(alpha: 0.28),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.36),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(LibraryMetrics.cardRadius),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Book spine accent inspired by classic leather bindings.
                  Container(
                    width: 7,
                    color: spineColor,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: spineColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: spineColor.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Icon(
                                  leadingIcon,
                                  color: isCompleted
                                      ? LibraryColors.foliageBright
                                      : LibraryColors.creamLight,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            collection.title,
                                            style: const TextStyle(
                                              fontFamily: 'Lora',
                                              fontSize: 16.5,
                                              fontWeight: FontWeight.w700,
                                              color: LibraryColors.creamLight,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        _StatusBadge(
                                          label: statusBadge,
                                          color: statusColor,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      collection.subtitle,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: LibraryColors.parchmentSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (hasStarted) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: progressValue,
                                minHeight: 5,
                                backgroundColor: LibraryColors.espressoDeep
                                    .withValues(alpha: 0.72),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isCompleted
                                      ? LibraryColors.foliageBright
                                      : isGameOver
                                          ? LibraryColors.terracottaLight
                                          : spineColor,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  hasStarted
                                      ? '${p.currentIndex}/${p.totalQuestions} obras · ${p.score} pts · ${p.tomos} tomos'
                                      : '20 obras · 5 tomos disponibles',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: LibraryColors.parchmentSoft,
                                  ),
                                ),
                              ),
                              if (onReset != null)
                                IconButton(
                                  tooltip: 'Reiniciar colección',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: onReset,
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 19,
                                    color: LibraryColors.parchmentSoft,
                                  ),
                                ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    ctaLabel,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: statusColor,
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: statusColor,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(LibraryMetrics.chipRadius),
        border: Border.all(
          color: color.withValues(alpha: 0.42),
          width: 0.9,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
