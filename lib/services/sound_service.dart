import 'package:audioplayers/audioplayers.dart';

/// Abstraction for playing short sound effects during the quiz.
abstract class SoundController {
  bool get isMuted;
  set isMuted(bool value);

  Future<void> playCorrect();
  Future<void> playIncorrect();
  Future<void> playLastTomoWarning();
  Future<void> playApplause();
  Future<void> dispose();
}

/// Asset-backed sound controller using [AudioPlayer].
/// Keeps `aplausos.wav` for completions/victories and uses clean chimes
/// for answer feedback and warnings.
class AppSoundController implements SoundController {
  AppSoundController({bool muted = false}) : _isMuted = muted;

  final AudioPlayer _player = AudioPlayer();
  bool _isMuted;

  @override
  bool get isMuted => _isMuted;

  @override
  set isMuted(bool value) {
    _isMuted = value;
    if (value) {
      _player.stop().catchError((_) {});
    }
  }

  Future<void> _playAsset(String assetRelativePath) async {
    if (_isMuted) return;
    try {
      await _player.stop();
      await _player.play(AssetSource(assetRelativePath));
    } catch (_) {
      // Ignore audio errors on platforms or test environments without audio.
    }
  }

  @override
  Future<void> playCorrect() => _playAsset('sounds/correcto.wav');

  @override
  Future<void> playIncorrect() => _playAsset('sounds/incorrecto.wav');

  @override
  Future<void> playLastTomoWarning() => _playAsset('sounds/alerta.wav');

  @override
  Future<void> playApplause() => _playAsset('sounds/aplausos.wav');

  @override
  Future<void> dispose() async {
    try {
      await _player.dispose();
    } catch (_) {}
  }
}

/// Silent [SoundController] used in widget/unit tests.
class NoopSoundController implements SoundController {
  NoopSoundController({this.isMuted = false});

  @override
  bool isMuted;

  int applauseCount = 0;
  int correctCount = 0;
  int incorrectCount = 0;
  int warningCount = 0;

  @override
  Future<void> playApplause() async {
    if (!isMuted) applauseCount++;
  }

  @override
  Future<void> playCorrect() async {
    if (!isMuted) correctCount++;
  }

  @override
  Future<void> playIncorrect() async {
    if (!isMuted) incorrectCount++;
  }

  @override
  Future<void> playLastTomoWarning() async {
    if (!isMuted) warningCount++;
  }

  @override
  Future<void> dispose() async {}
}
