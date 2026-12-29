import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/book_collection.dart';
import '../services/progress_service.dart';
import '../services/share_service.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/library_widgets.dart';

/// Settings screen keeping the warm private-library aesthetic:
/// - Sound effects toggle
/// - Persistent local history (last 10 finished runs) with share & clear
/// - Suggestions / contact mailto button
/// - Dynamic app version read from package metadata (`pubspec.yaml`)
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.progressService,
    required this.soundController,
    this.shareService = const AppShareService(),
    this.versionLoader,
  });

  static const String contactEmail = 'galvan.rodolfo@gmail.com';

  final ProgressService progressService;
  final SoundController soundController;
  final ShareService shareService;
  final Future<String> Function()? versionLoader;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _soundEnabled;
  late List<GameHistoryEntry> _history;
  String? _appVersion;

  @override
  void initState() {
    super.initState();
    _soundEnabled = widget.progressService.isSoundEnabled;
    _history = widget.progressService.loadHistory();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      String label;
      if (widget.versionLoader != null) {
        label = await widget.versionLoader!();
      } else {
        final info = await PackageInfo.fromPlatform();
        final build = info.buildNumber.trim();
        label = build.isEmpty ? info.version : '${info.version} ($build)';
      }
      if (!mounted) return;
      setState(() {
        _appVersion = label;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _appVersion = null;
      });
    }
  }

  Future<void> _toggleSound(bool enabled) async {
    await widget.progressService.setSoundEnabled(enabled);
    widget.soundController.isMuted = !enabled;
    setState(() {
      _soundEnabled = enabled;
    });
  }

  Future<void> _shareHistory(BuildContext buttonContext) async {
    if (_history.isEmpty) return;
    final text = formatHistoryShareText(_history);
    try {
      await widget.shareService.shareText(
        text,
        subject: 'Historial de Reto Literario',
        context: buttonContext,
      );
    } catch (_) {
      _showMessage('No se pudo abrir el menú para compartir.');
    }
  }

  Future<void> _shareEntry(
    GameHistoryEntry entry,
    BuildContext buttonContext,
  ) async {
    final text = formatGameResultShareText(
      score: entry.score,
      totalErrors: entry.totalErrors,
      completedCollections: entry.completedCollections,
      totalCollections: entry.totalCollections,
      tomosRemaining: entry.tomosRemaining,
      isVictory: entry.isVictory,
    );
    try {
      await widget.shareService.shareText(
        text,
        subject: 'Mi puntaje en Reto Literario',
        context: buttonContext,
      );
    } catch (_) {
      _showMessage('No se pudo abrir el menú para compartir.');
    }
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showLibraryConfirmDialog(
      context,
      title: 'Borrar historial',
      message:
          '¿Seguro que quieres borrar los ${_history.length} puntajes guardados en el dispositivo?',
      confirmLabel: 'Borrar',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;

    await widget.progressService.clearHistory();
    setState(() {
      _history = const [];
    });
    _showMessage('Historial borrado.');
  }

  Future<void> _openContactEmail() async {
    final uri = Uri(
      scheme: 'mailto',
      path: SettingsScreen.contactEmail,
      queryParameters: const {'subject': 'Sugerencias - Reto Literario'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        await _showEmailFallback();
      }
    } catch (_) {
      if (mounted) {
        await _showEmailFallback();
      }
    }
  }

  Future<void> _showEmailFallback() async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: LibraryColors.walnutElevated,
        content: const Text(
          'No se encontró una app de correo. '
          'Escribinos a ${SettingsScreen.contactEmail}',
          style: TextStyle(color: LibraryColors.creamLight),
        ),
        action: SnackBarAction(
          label: 'Copiar',
          textColor: LibraryColors.sconceGlow,
          onPressed: () {
            Clipboard.setData(
              const ClipboardData(text: SettingsScreen.contactEmail),
            );
          },
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: LibraryColors.walnutElevated,
        content: Text(
          message,
          style: const TextStyle(color: LibraryColors.creamLight),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Configuración'),
      ),
      body: LibraryBackdrop(
        scrimStrength: 0.78,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: LibraryMetrics.maxContentWidth,
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  LibraryMetrics.pagePadding,
                  10,
                  LibraryMetrics.pagePadding,
                  28,
                ),
                children: [
                  // Sound toggle section.
                  const _SectionLabel(
                    icon: Icons.volume_up_rounded,
                    label: 'Audio',
                  ),
                  const SizedBox(height: 8),
                  LibraryPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      borderRadius: BorderRadius.circular(
                        LibraryMetrics.cardRadius - 4,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SwitchListTile(
                        value: _soundEnabled,
                        onChanged: _toggleSound,
                        activeThumbColor: LibraryColors.espressoDeep,
                        activeTrackColor: LibraryColors.brassGold,
                        inactiveThumbColor: LibraryColors.parchmentSoft,
                        inactiveTrackColor: LibraryColors.espressoDeep,
                        secondary: Icon(
                          _soundEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: _soundEnabled
                              ? LibraryColors.sconceGlow
                              : LibraryColors.parchmentSoft,
                        ),
                        title: const Text(
                          'Sonido',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: LibraryColors.creamLight,
                          ),
                        ),
                        subtitle: Text(
                          _soundEnabled
                              ? 'Efectos de sonido activados'
                              : 'Efectos de sonido silenciados',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: LibraryColors.parchmentSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Persistent history section (last 10 results).
                  Row(
                    children: [
                      const Expanded(
                        child: _SectionLabel(
                          icon: Icons.history_rounded,
                          label: 'Historial de puntajes',
                        ),
                      ),
                      Text(
                        '${_history.length}/${GameHistoryEntry.maxEntries}',
                        style: textTheme.bodySmall?.copyWith(
                          color: LibraryColors.parchmentSoft,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LibraryPanel(
                    padding: const EdgeInsets.all(14),
                    child: _history.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.auto_stories_outlined,
                                  size: 36,
                                  color: LibraryColors.brassGold,
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'Todavía no hay partidas finalizadas.\n'
                                  'Se guardarán hasta los últimos 10 resultados en este dispositivo.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: LibraryColors.parchmentSoft,
                                    fontSize: 13.5,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Builder(
                                      builder: (btnCtx) => OutlinedButton.icon(
                                        onPressed: () => _shareHistory(btnCtx),
                                        icon: const Icon(
                                          Icons.share_rounded,
                                          size: 18,
                                          color: LibraryColors.brassGold,
                                        ),
                                        label: const Text('Compartir'),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _confirmClearHistory,
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(
                                          color: LibraryColors.terracottaLight
                                              .withValues(alpha: 0.55),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: LibraryColors.terracottaLight,
                                      ),
                                      label: const Text(
                                        'Borrar',
                                        style: TextStyle(
                                          color: LibraryColors.terracottaLight,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Divider(height: 1),
                              const SizedBox(height: 6),
                              ...List.generate(_history.length, (idx) {
                                final entry = _history[idx];
                                return Column(
                                  children: [
                                    _HistoryRow(
                                      entry: entry,
                                      onShare: (btnCtx) =>
                                          _shareEntry(entry, btnCtx),
                                    ),
                                    if (idx < _history.length - 1)
                                      Divider(
                                        height: 1,
                                        color: LibraryColors.brassGold
                                            .withValues(alpha: 0.14),
                                      ),
                                  ],
                                );
                              }),
                            ],
                          ),
                  ),
                  const SizedBox(height: 22),

                  // Contact & suggestions section.
                  const _SectionLabel(
                    icon: Icons.mail_outline_rounded,
                    label: 'Sugerencias y contacto',
                  ),
                  const SizedBox(height: 8),
                  LibraryPanel(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          '¿Encontraste un error o querés proponer nuevas obras y autores?',
                          style: TextStyle(
                            color: LibraryColors.parchmentSoft,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _openContactEmail,
                          icon: const Icon(Icons.send_rounded, size: 18),
                          label: const Text('Enviar sugerencia por correo'),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          SettingsScreen.contactEmail,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: LibraryColors.parchmentSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Dynamic app version footer.
                  const GildedRule(width: 110),
                  const SizedBox(height: 10),
                  Text(
                    _appVersion == null
                        ? 'Reto Literario'
                        : 'Reto Literario · Versión $_appVersion',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: LibraryColors.parchmentSoft.withValues(alpha: 0.8),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '100% local · Sin conexión ni cuentas',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color:
                          LibraryColors.parchmentSoft.withValues(alpha: 0.62),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: LibraryColors.brassGold),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Lora',
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: LibraryColors.creamLight,
          ),
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.entry,
    required this.onShare,
  });

  final GameHistoryEntry entry;
  final void Function(BuildContext buttonContext) onShare;

  @override
  Widget build(BuildContext context) {
    final badgeColor = entry.isVictory
        ? LibraryColors.foliageBright
        : LibraryColors.terracottaLight;
    final icon = entry.isVictory
        ? Icons.emoji_events_rounded
        : Icons.auto_stories_outlined;
    final outcomeLabel = entry.isVictory ? 'Victoria' : 'Sin tomos';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: badgeColor.withValues(alpha: 0.4),
              ),
            ),
            child: Icon(icon, size: 20, color: badgeColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${entry.score} pts',
                      style: const TextStyle(
                        fontFamily: 'Lora',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: LibraryColors.creamLight,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.38),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        outcomeLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${entry.completedCollections}/${entry.totalCollections} colecciones · '
                  '${entry.totalErrors}/${GlobalTomosRules.maxTotalErrors} errores · '
                  '${entry.tomosRemaining} tomos',
                  style: const TextStyle(
                    fontSize: 12,
                    color: LibraryColors.parchmentSoft,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatSpanishDateTime(entry.playedAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: LibraryColors.parchmentSoft.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          Builder(
            builder: (btnCtx) => IconButton(
              tooltip: 'Compartir resultado',
              onPressed: () => onShare(btnCtx),
              icon: const Icon(
                Icons.share_rounded,
                size: 19,
                color: LibraryColors.brassGold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
