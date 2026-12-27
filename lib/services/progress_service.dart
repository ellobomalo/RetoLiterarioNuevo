import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/book_collection.dart';

/// Persists per-collection quiz progress and audio preferences locally.
class ProgressService {
  ProgressService._(this._prefs);

  static const String _progressPrefix = 'progress_';
  static const String _soundEnabledKey = 'sound_enabled';

  final SharedPreferences _prefs;

  /// Creates a [ProgressService] backed by [SharedPreferences].
  static Future<ProgressService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return ProgressService._(prefs);
  }

  /// Creates a [ProgressService] from an existing [SharedPreferences] instance.
  factory ProgressService.fromPrefs(SharedPreferences prefs) {
    return ProgressService._(prefs);
  }

  bool get isSoundEnabled => _prefs.getBool(_soundEnabledKey) ?? true;

  Future<void> setSoundEnabled(bool enabled) async {
    await _prefs.setBool(_soundEnabledKey, enabled);
  }

  CollectionProgress? loadProgress(String collectionId) {
    final raw = _prefs.getString('$_progressPrefix$collectionId');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return CollectionProgress.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Map<String, CollectionProgress> loadAllProgress(
    List<LiteraryCollection> collections,
  ) {
    final result = <String, CollectionProgress>{};
    for (final c in collections) {
      final progress = loadProgress(c.id);
      if (progress != null) {
        result[c.id] = progress;
      }
    }
    return result;
  }

  Future<void> saveProgress(CollectionProgress progress) async {
    final encoded = jsonEncode(progress.toJson());
    await _prefs.setString('$_progressPrefix${progress.collectionId}', encoded);
  }

  Future<void> clearCollectionProgress(String collectionId) async {
    await _prefs.remove('$_progressPrefix$collectionId');
  }

  Future<void> clearAllProgress(List<LiteraryCollection> collections) async {
    for (final c in collections) {
      await clearCollectionProgress(c.id);
    }
  }

  /// Returns true when every collection in [collections] has been completed.
  bool isGlobalVictory(
    List<LiteraryCollection> collections,
    Map<String, CollectionProgress> progressMap,
  ) {
    if (collections.isEmpty) return false;
    for (final c in collections) {
      final p = progressMap[c.id];
      if (p == null || !p.isCompleted) return false;
    }
    return true;
  }
}
