import 'package:material_ui/material_ui.dart';

import '../models/book_collection.dart';
import '../theme/app_theme.dart';
import 'library_widgets.dart';

/// Shared confirmation dialog styled to match the warm library theme.
Future<bool> showLibraryConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  bool destructive = false,
  IconData icon = Icons.menu_book_rounded,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          Icon(
            icon,
            color: destructive
                ? LibraryColors.terracottaLight
                : LibraryColors.brassGold,
            size: 24,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(title)),
        ],
      ),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: LibraryColors.terracotta,
                  foregroundColor: LibraryColors.creamLight,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

/// Shows the game instructions modal dialog with a clear visual Tomo legend.
Future<void> showInstructionsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.menu_book_rounded, color: LibraryColors.brassGold),
          SizedBox(width: 10),
          Expanded(child: Text('Reglas del Reto')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _InstructionRow(
              number: '1',
              text:
                  'Elige una colección literaria: Universal, Latinoamericana o Argentina.',
            ),
            const SizedBox(height: 12),
            const _InstructionRow(
              number: '2',
              text:
                  'Por cada obra verás 3 autores (A, B y C). Acierta para sumar 1 punto.',
            ),
            const SizedBox(height: 12),
            const _InstructionRow(
              number: '3',
              text:
                  'Tienes 5 Tomos para toda la partida (compartidos entre las 3 colecciones). Cada 5 errores acumulados pierdes 1 tomo (máximo 25 errores).',
            ),
            const SizedBox(height: 12),
            // Visual recognition legend for the Tomos life system.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: LibraryColors.mahoganyDark.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: LibraryColors.brassGold.withValues(alpha: 0.22),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TomoIcon(active: true, width: 18, height: 23),
                  SizedBox(width: 5),
                  TomoIcon(active: true, width: 18, height: 23),
                  SizedBox(width: 5),
                  TomoIcon(active: true, width: 18, height: 23),
                  SizedBox(width: 5),
                  TomoIcon(active: true, width: 18, height: 23),
                  SizedBox(width: 5),
                  TomoIcon(active: false, width: 18, height: 23),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      '5 Tomos globales · máx. 25 errores',
                      style: TextStyle(
                        fontSize: 12,
                        color: LibraryColors.parchmentSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const _InstructionRow(
              number: '4',
              text:
                  'El objetivo es completar las 3 colecciones. Cuando quede 1 solo tomo verás un aviso. Al llegar a 25 errores finaliza la partida.',
            ),
            const SizedBox(height: 12),
            const _InstructionRow(
              number: '5',
              text:
                  'Tu avance y tus últimos 10 resultados se guardan localmente en el dispositivo.',
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Entendido'),
        ),
      ],
    ),
  );
}

class _InstructionRow extends StatelessWidget {
  const _InstructionRow({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: LibraryColors.saddleBrown,
            shape: BoxShape.circle,
            border: Border.all(
              color: LibraryColors.brassGold.withValues(alpha: 0.65),
            ),
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: LibraryColors.creamLight,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: LibraryColors.parchment,
                  height: 1.4,
                ),
          ),
        ),
      ],
    );
  }
}

/// Shows the overall score summary across all collections.
Future<void> showScoreDialog(
  BuildContext context, {
  required List<LiteraryCollection> collections,
  required Map<String, CollectionProgress> progressMap,
  required Future<void> Function() onResetAll,
}) {
  var totalScore = 0;
  var totalErrors = 0;
  var totalAnswered = 0;
  for (final c in collections) {
    final p = progressMap[c.id];
    if (p != null) {
      totalScore += p.score;
      totalErrors += p.totalErrors;
      totalAnswered += p.score + p.totalErrors;
    }
  }
  final accuracy =
      totalAnswered == 0 ? 0 : ((totalScore / totalAnswered) * 100).round();

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.workspace_premium_rounded, color: LibraryColors.brassGold),
          SizedBox(width: 10),
          Expanded(child: Text('Puntaje General')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (progressMap.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    Icon(
                      Icons.auto_stories_outlined,
                      size: 42,
                      color: LibraryColors.brassGold,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Todavía no registraste partidas.\n¡Elige una colección para comenzar!',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: LibraryColors.mahoganyDark.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: LibraryColors.brassGold.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _ScoreMetric(
                      label: 'Puntos',
                      value: '$totalScore',
                      color: LibraryColors.sconceGlow,
                    ),
                    _ScoreMetric(
                      label: 'Precisión',
                      value: '$accuracy%',
                      color: LibraryColors.foliageBright,
                    ),
                    _ScoreMetric(
                      label: 'Errores',
                      value: '$totalErrors',
                      color: LibraryColors.terracottaLight,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ...collections.map((c) {
                final p = progressMap[c.id];
                final progressValue = (p == null || p.totalQuestions == 0)
                    ? 0.0
                    : (p.currentIndex / p.totalQuestions).clamp(0.0, 1.0);
                final subtitle = p == null
                    ? 'Sin comenzar'
                    : '${p.score} pts · ${p.totalErrors} errores · ${p.tomos} tomos';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: LibraryColors.creamLight,
                              ),
                            ),
                          ),
                          if (p != null && p.isCompleted)
                            const Icon(
                              Icons.verified_rounded,
                              size: 18,
                              color: LibraryColors.foliageBright,
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: LibraryColors.parchmentSoft,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progressValue,
                          minHeight: 5,
                          backgroundColor:
                              LibraryColors.espressoDeep.withValues(alpha: 0.7),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            p?.isCompleted == true
                                ? LibraryColors.foliageBright
                                : LibraryColors.brassGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
      actions: [
        if (progressMap.isNotEmpty)
          TextButton(
            onPressed: () async {
              final confirmed = await showLibraryConfirmDialog(
                dialogContext,
                title: 'Reiniciar todo',
                message:
                    '¿Seguro que quieres borrar el progreso de todas las colecciones?',
                confirmLabel: 'Borrar todo',
                destructive: true,
                icon: Icons.delete_outline_rounded,
              );
              if (confirmed) {
                await onResetAll();
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              }
            },
            style: TextButton.styleFrom(
              foregroundColor: LibraryColors.terracottaLight,
            ),
            child: const Text('Reiniciar todo'),
          ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );
}

class _ScoreMetric extends StatelessWidget {
  const _ScoreMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: LibraryColors.parchmentSoft,
          ),
        ),
      ],
    );
  }
}
