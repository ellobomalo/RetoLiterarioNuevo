import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/progress_service.dart';
import '../services/quiz_repository.dart';
import '../services/share_service.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/library_widgets.dart';
import 'presentation_screen.dart';

/// Atmospheric presentation screen inspired by the library room.
/// Auto-advances to [PresentationScreen] after [introDuration] (3.5 s) and
/// can be skipped immediately by tapping anywhere or pressing a key.
class IntroScreen extends StatefulWidget {
  const IntroScreen({
    super.key,
    required this.progressService,
    required this.repository,
    required this.soundController,
    this.shareService = const AppShareService(),
    this.versionLoader,
    this.introDuration = const Duration(milliseconds: 3500),
  });

  final ProgressService progressService;
  final QuizRepository repository;
  final SoundController soundController;
  final ShareService shareService;
  final Future<String> Function()? versionLoader;
  final Duration introDuration;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  Timer? _advanceTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.introDuration,
    );
    _fadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _scaleIn = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
    _advanceTimer = Timer(widget.introDuration, _goToHub);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect OS reduced-motion preference by advancing without delay.
    if (MediaQuery.disableAnimationsOf(context) && !_navigated) {
      _advanceTimer?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToHub());
    }
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _goToHub() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _advanceTimer?.cancel();

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => PresentationScreen(
          progressService: widget.progressService,
          repository: widget.repository,
          soundController: widget.soundController,
          shareService: widget.shareService,
          versionLoader: widget.versionLoader,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Semantics(
        label: 'Presentación de Reto Literario. Toca para omitir.',
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _goToHub,
          child: LibraryBackdrop(
            scrimStrength: 0.56,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 24,
                ),
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: _fadeIn,
                      child: ScaleTransition(
                        scale: _scaleIn,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: LibraryColors.brassGold
                                      .withValues(alpha: 0.6),
                                  width: 1.4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: LibraryColors.sconceGlow
                                        .withValues(alpha: 0.22),
                                    blurRadius: 28,
                                    spreadRadius: 2,
                                  ),
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.55),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24.5),
                                child: Image.asset(
                                  'assets/img/icono_app.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Icon(
                                      Icons.auto_stories_rounded,
                                      size: 46,
                                      color: LibraryColors.sconceGlow,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            Text(
                              'Reto Literario',
                              textAlign: TextAlign.center,
                              style: textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: LibraryColors.creamLight,
                                letterSpacing: 0.6,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    blurRadius: 18,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            const GildedRule(width: 170),
                            const SizedBox(height: 12),
                            Text(
                              'Una biblioteca de desafíos',
                              textAlign: TextAlign.center,
                              style: textTheme.titleMedium?.copyWith(
                                fontFamily: 'Lora',
                                color: LibraryColors.parchment,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: _fadeIn,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 120,
                            child: AnimatedBuilder(
                              animation: _controller,
                              builder: (_, _) => ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: _controller.value,
                                  minHeight: 2.5,
                                  backgroundColor:
                                      LibraryColors.creamLight.withValues(
                                    alpha: 0.16,
                                  ),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    LibraryColors.brassGold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Toca para entrar',
                            style: textTheme.bodySmall?.copyWith(
                              color: LibraryColors.parchmentSoft.withValues(
                                alpha: 0.78,
                              ),
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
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
