import 'package:material_ui/material_ui.dart';

import 'screens/intro_screen.dart';
import 'services/progress_service.dart';
import 'services/quiz_repository.dart';
import 'services/share_service.dart';
import 'services/sound_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final progressService = await ProgressService.create();
  runApp(
    RetoLiterarioApp(
      progressService: progressService,
      repository: QuizRepository(),
      soundController: AppSoundController(
        muted: !progressService.isSoundEnabled,
      ),
    ),
  );
}

/// Root widget for the Reto Literario app.
class RetoLiterarioApp extends StatelessWidget {
  const RetoLiterarioApp({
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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reto Literario',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.library(),
      home: IntroScreen(
        progressService: progressService,
        repository: repository,
        soundController: soundController,
        shareService: shareService,
        versionLoader: versionLoader,
      ),
    );
  }
}
