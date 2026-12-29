import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../models/book_collection.dart';

/// Abstraction for invoking the OS native share sheet (Android / iOS).
abstract class ShareService {
  Future<void> shareText(
    String text, {
    String? subject,
    BuildContext? context,
  });
}

/// Default implementation backed by `share_plus` (native share sheet).
class AppShareService implements ShareService {
  const AppShareService();

  @override
  Future<void> shareText(
    String text, {
    String? subject,
    BuildContext? context,
  }) async {
    Rect? origin;
    if (context != null) {
      final renderObject = context.findRenderObject();
      if (renderObject is RenderBox && renderObject.hasSize) {
        origin = renderObject.localToGlobal(Offset.zero) & renderObject.size;
      }
    }

    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: subject,
        sharePositionOrigin: origin,
      ),
    );
  }
}

/// No-op share implementation for widget and unit tests.
class NoopShareService implements ShareService {
  final List<String> sharedTexts = [];

  @override
  Future<void> shareText(
    String text, {
    String? subject,
    BuildContext? context,
  }) async {
    sharedTexts.add(text);
  }
}

/// Formats a date as `DD/MM/YYYY · HH:mm` without requiring `intl`.
String formatSpanishDateTime(DateTime dt) {
  final local = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} · '
      '${two(local.hour)}:${two(local.minute)}';
}

/// Builds a concise, friendly share message for a single finished game run.
String formatGameResultShareText({
  required int score,
  required int totalErrors,
  required int completedCollections,
  required int totalCollections,
  required int tomosRemaining,
  required bool isVictory,
}) {
  final headline = isVictory
      ? '¡Completé todas las colecciones de Reto Literario!'
      : 'Mi resultado en Reto Literario:';

  return '$headline\n'
      'Puntaje: $score pts\n'
      'Colecciones completadas: $completedCollections/$totalCollections\n'
      'Errores acumulados: $totalErrors/${GlobalTomosRules.maxTotalErrors}\n'
      'Tomos restantes: $tomosRemaining/${GlobalTomosRules.maxTomos}\n\n'
      '¿Te animás a superarlo?';
}

/// Builds a readable summary of the saved match history (up to 10 entries).
String formatHistoryShareText(List<GameHistoryEntry> entries) {
  final buffer = StringBuffer()
    ..writeln('Historial de puntajes - Reto Literario')
    ..writeln();

  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    final outcome = e.isVictory ? 'Victoria' : 'Sin tomos';
    buffer.writeln(
      '${i + 1}. $outcome · ${e.score} pts · '
      '${e.completedCollections}/${e.totalCollections} colecciones · '
      '${e.totalErrors}/${GlobalTomosRules.maxTotalErrors} errores '
      '(${formatSpanishDateTime(e.playedAt)})',
    );
  }

  return buffer.toString().trimRight();
}
