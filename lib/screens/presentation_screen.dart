import 'package:material_ui/material_ui.dart';

import '../models/book_collection.dart';
import '../services/progress_service.dart';
import '../services/quiz_repository.dart';
import '../services/share_service.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/library_widgets.dart';
import 'quiz_screen.dart';
import 'settings_screen.dart';

/// Main game hub reached right after [IntroScreen].
/// Fits cleanly within the viewport height and width without vertical scrolling.
class PresentationScreen extends StatefulWidget {
  const PresentationScreen({
    super.key,
    required this.progressService,
    required this.repository,
    required this.soundController,
    this.shareService = const AppShareService(),
    this.versionLoader,
  });

  final ProgressService progressService;
  final QuizRepository repository;
  final SoundController soundController;
  final ShareService shareService;
  final Future<String> Function()? versionLoader;

  @override
  State<PresentationScreen> createState() => _PresentationScreenState();
}

class _PresentationScreenState extends State<PresentationScreen> {
  Map<String, CollectionProgress> _progressMap = const {};
  int _globalErrors = 0;

  @override
  void initState() {
    super.initState();
    widget.soundController.isMuted = !widget.progressService.isSoundEnabled;
    _refreshProgress();
  }

  void _refreshProgress() {
    setState(() {
      _progressMap = widget.progressService.loadAllProgress(
        LiteraryCollection.all,
      );
      _globalErrors = widget.progressService.loadGlobalErrors(
        LiteraryCollection.all,
      );
    });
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
    _refreshProgress();
  }

  Future<void> _openCollection(LiteraryCollection collection) async {
    final existing = _progressMap[collection.id];
    final isGlobalGameOver = GlobalTomosRules.isGameOver(_globalErrors);
    final isAllCompleted = widget.progressService.isGlobalVictory(
      LiteraryCollection.all,
      _progressMap,
    );

    if (isGlobalGameOver) {
      final restart = await showLibraryConfirmDialog(
        context,
        title: 'Sin tomos disponibles',
        message:
            'Llegaste al límite de ${GlobalTomosRules.maxTotalErrors} errores en la partida actual.\n'
            '¿Quieres comenzar una nueva partida con 5 tomos nuevos?',
        confirmLabel: 'Nueva partida',
        icon: Icons.auto_stories_outlined,
      );
      if (!restart || !mounted) return;
      await widget.progressService.clearAllProgress(LiteraryCollection.all);
      _refreshProgress();
    } else if (isAllCompleted) {
      final replayAll = await showLibraryConfirmDialog(
        context,
        title: '¡Partida completada!',
        message:
            'Ya completaste todas las colecciones.\n'
            '¿Quieres comenzar una nueva partida con 5 tomos nuevos?',
        confirmLabel: 'Nueva partida',
        icon: Icons.emoji_events_rounded,
      );
      if (!replayAll || !mounted) return;
      await widget.progressService.clearAllProgress(LiteraryCollection.all);
      _refreshProgress();
    } else if (existing != null && existing.isCompleted) {
      final replay = await showLibraryConfirmDialog(
        context,
        title: collection.title,
        message:
            'Ya completaste esta colección (${existing.score}/${existing.totalQuestions} puntos).\n'
            '¿Quieres volver a jugarla? Tus tomos globales se mantienen.',
        confirmLabel: 'Volver a jugar',
        icon: Icons.workspace_premium_rounded,
      );
      if (!replay || !mounted) return;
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
          shareService: widget.shareService,
          versionLoader: widget.versionLoader,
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
      message:
          '¿Quieres reiniciar tu avance en "${collection.title}"?\n'
          'Los tomos y errores acumulados globales se mantienen.',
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
    for (final c in LiteraryCollection.all) {
      final p = _progressMap[c.id];
      if (p != null) {
        totalScore += p.score;
      }
    }
    final globalTomos = GlobalTomosRules.tomosRemainingForErrors(_globalErrors);
    final isLastTomo = globalTomos == 1;
    final isGameOver = globalTomos == 0;
    final errorsLeft =
        (GlobalTomosRules.maxTotalErrors - _globalErrors).clamp(0, 25);

    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Reto Literario'),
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
        scrimStrength: 0.72,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 720;
              final hPadding = compact ? 16.0 : LibraryMetrics.pagePadding;
              final sectionGap = compact ? 10.0 : 16.0;
              final cardGap = compact ? 8.0 : 12.0;

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: LibraryMetrics.maxContentWidth,
                    maxHeight: constraints.maxHeight,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      hPadding,
                      compact ? 4 : 8,
                      hPadding,
                      compact ? 10 : 18,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Editorial heading.
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Elige tu colección',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (compact
                                      ? textTheme.headlineSmall
                                      : textTheme.headlineMedium)
                                  ?.copyWith(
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
                            SizedBox(height: compact ? 3 : 6),
                            GildedRule(width: compact ? 110 : 130),
                            SizedBox(height: compact ? 4 : 7),
                            Text(
                              'Completa las 3 colecciones sin perder tus 5 tomos',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                fontSize: compact ? 12 : 13.5,
                                color: LibraryColors.parchment,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: sectionGap),

                        // System-status overview strip (global score & tomos).
                        LibraryPanel(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 10 : 16,
                            vertical: compact ? 8 : 11,
                          ),
                          backgroundColor:
                              LibraryColors.mahoganyDark.withValues(alpha: 0.80),
                          borderColor: (isLastTomo || isGameOver)
                              ? LibraryColors.terracotta.withValues(alpha: 0.65)
                              : LibraryColors.brassGold.withValues(alpha: 0.25),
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
                                compact: compact,
                              ),
                              _VerticalDividerLine(compact: compact),
                              _SummaryPill(
                                icon: Icons.star_rounded,
                                label: 'Puntos',
                                value: '$totalScore',
                                valueColor: LibraryColors.creamLight,
                                compact: compact,
                              ),
                              _VerticalDividerLine(compact: compact),
                              _SummaryPill(
                                icon: Icons.auto_stories_rounded,
                                label: 'Tomos',
                                value:
                                    '$globalTomos/${GlobalTomosRules.maxTomos}',
                                valueColor: (isLastTomo || isGameOver)
                                    ? LibraryColors.terracottaLight
                                    : LibraryColors.foliageBright,
                                compact: compact,
                              ),
                            ],
                          ),
                        ),

                        if (isLastTomo) ...[
                          SizedBox(height: compact ? 6 : 8),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: compact ? 4 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4F2014)
                                  .withValues(alpha: 0.86),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: LibraryColors.terracottaLight
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 15,
                                  color: LibraryColors.terracottaLight,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Último tomo · $errorsLeft ${errorsLeft == 1 ? "error restante" : "errores restantes"}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: compact ? 11 : 12,
                                      fontWeight: FontWeight.w600,
                                      color: LibraryColors.creamLight,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        SizedBox(height: sectionGap),

                        // 3 collection cards fitted dynamically with no scroll.
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              LiteraryCollection.all.length,
                              (idx) {
                                final collection = LiteraryCollection.all[idx];
                                final isLast =
                                    idx == LiteraryCollection.all.length - 1;
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      bottom: isLast ? 0 : cardGap,
                                    ),
                                    child: _CollectionCard(
                                      collection: collection,
                                      spineColor:
                                          _spineColorFor(collection.id),
                                      progress: _progressMap[collection.id],
                                      isGlobalGameOver: isGameOver,
                                      compact: compact,
                                      onTap: () => _openCollection(collection),
                                      onReset: _progressMap[collection.id]
                                                  ?.hasStarted ==
                                              true
                                          ? () => _confirmResetCollection(
                                                collection,
                                              )
                                          : null,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),

                        SizedBox(height: sectionGap),

                        // Secondary actions.
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: compact
                                    ? OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 44),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                      )
                                    : null,
                                onPressed: () => showScoreDialog(
                                  context,
                                  collections: LiteraryCollection.all,
                                  progressMap: _progressMap,
                                  onResetAll: () async {
                                    await widget.progressService
                                        .clearAllProgress(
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
                                style: compact
                                    ? OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 44),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                      )
                                    : null,
                                onPressed: () =>
                                    showInstructionsDialog(context),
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
                        SizedBox(height: compact ? 6 : 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.bookmark_added_outlined,
                              size: 13,
                              color: LibraryColors.parchmentSoft.withValues(
                                alpha: 0.72,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Tu progreso se guarda localmente',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: LibraryColors.parchmentSoft.withValues(
                                    alpha: 0.78,
                                  ),
                                  fontSize: compact ? 11 : 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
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
    required this.compact,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;
  final bool compact;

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
              Icon(
                icon,
                size: compact ? 13 : 15,
                color: LibraryColors.brassGold,
              ),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: compact ? 14 : 16,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              color: LibraryColors.parchmentSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDividerLine extends StatelessWidget {
  const _VerticalDividerLine({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: compact ? 22 : 28,
      color: LibraryColors.brassGold.withValues(alpha: 0.2),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.collection,
    required this.spineColor,
    required this.progress,
    required this.isGlobalGameOver,
    required this.compact,
    required this.onTap,
    this.onReset,
  });

  final LiteraryCollection collection;
  final Color spineColor;
  final CollectionProgress? progress;
  final bool isGlobalGameOver;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final hasStarted = p != null && p.hasStarted;
    final isCompleted = p?.isCompleted == true;
    final progressValue = (p == null || p.totalQuestions == 0)
        ? 0.0
        : (p.currentIndex / p.totalQuestions).clamp(0.0, 1.0);

    final String statusBadge;
    final String ctaLabel;
    final Color statusColor;
    final IconData leadingIcon;

    if (isGlobalGameOver && !isCompleted) {
      statusBadge = 'Sin tomos';
      ctaLabel = 'Nueva';
      statusColor = LibraryColors.terracottaLight;
      leadingIcon = Icons.auto_stories_outlined;
    } else if (!hasStarted) {
      statusBadge = 'Nueva';
      ctaLabel = 'Comenzar';
      statusColor = LibraryColors.sconceGlow;
      leadingIcon = Icons.menu_book_rounded;
    } else if (isCompleted) {
      statusBadge = 'Completada';
      ctaLabel = 'Rejugar';
      statusColor = LibraryColors.foliageBright;
      leadingIcon = Icons.workspace_premium_rounded;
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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Book spine accent inspired by classic leather bindings.
                Container(
                  width: 7,
                  color: spineColor,
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, cardConstraints) {
                      final tight = compact || cardConstraints.maxHeight < 118;
                      final ultraTight = cardConstraints.maxHeight < 80;
                      final vTop = ultraTight
                          ? 4.0
                          : tight
                              ? 6.0
                              : 12.0;
                      final vBot = ultraTight
                          ? 4.0
                          : tight
                              ? 5.0
                              : 12.0;
                      final iconSize = ultraTight
                          ? 28.0
                          : tight
                              ? 32.0
                              : 42.0;

                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          tight ? 11 : 14,
                          vTop,
                          tight ? 8 : 10,
                          vBot,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: iconSize,
                                  height: iconSize,
                                  decoration: BoxDecoration(
                                    color: spineColor.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(
                                      tight ? 9 : 12,
                                    ),
                                    border: Border.all(
                                      color: spineColor.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Icon(
                                    leadingIcon,
                                    color: isCompleted
                                        ? LibraryColors.foliageBright
                                        : LibraryColors.creamLight,
                                    size: tight ? 17 : 22,
                                  ),
                                ),
                                SizedBox(width: tight ? 10 : 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              collection.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: 'Lora',
                                                fontSize: tight ? 14.0 : 16.5,
                                                fontWeight: FontWeight.w700,
                                                height: 1.15,
                                                color: LibraryColors.creamLight,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          _StatusBadge(
                                            label: statusBadge,
                                            color: statusColor,
                                            compact: tight,
                                          ),
                                        ],
                                      ),
                                      if (!ultraTight) ...[
                                        const SizedBox(height: 1),
                                        Text(
                                          collection.subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: tight ? 11.0 : 12.5,
                                            height: 1.15,
                                            color: LibraryColors.parchmentSoft,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (hasStarted) ...[
                              SizedBox(height: tight ? 4 : 9),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progressValue,
                                  minHeight: tight ? 4 : 5,
                                  backgroundColor: LibraryColors.espressoDeep
                                      .withValues(alpha: 0.72),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isCompleted
                                        ? LibraryColors.foliageBright
                                        : isGlobalGameOver
                                            ? LibraryColors.terracottaLight
                                            : spineColor,
                                  ),
                                ),
                              ),
                            ],
                            SizedBox(height: tight ? 3 : 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    hasStarted
                                        ? '${p.currentIndex}/${p.totalQuestions} obras · ${p.score} pts'
                                        : '20 obras por descubrir',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: tight ? 11 : 12,
                                      height: 1.1,
                                      color: LibraryColors.parchmentSoft,
                                    ),
                                  ),
                                ),
                                if (onReset != null)
                                  SizedBox(
                                    width: tight ? 26 : 34,
                                    height: tight ? 20 : 30,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      tooltip: 'Reiniciar colección',
                                      onPressed: onReset,
                                      icon: Icon(
                                        Icons.refresh_rounded,
                                        size: tight ? 16 : 19,
                                        color: LibraryColors.parchmentSoft,
                                      ),
                                    ),
                                  ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      ctaLabel,
                                      style: TextStyle(
                                        fontSize: tight ? 11.5 : 12.5,
                                        height: 1.1,
                                        fontWeight: FontWeight.w700,
                                        color: statusColor,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: tight ? 16 : 18,
                                      color: statusColor,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.color,
    required this.compact,
  });

  final String label;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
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
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
