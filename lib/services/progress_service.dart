import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/book_collection.dart';

/// Persists per-collection quiz progress, global run errors (tomos),
/// finished-game history (max 10 records), and audio preferences locally.
class ProgressService {
  ProgressService._(this._prefs);

  static const String _progressPrefix = 'progress_';
  static const String _soundEnabledKey = 'sound_enabled';
  static const String _globalErrorsKey = 'global_total_errors';
  static const String _gameHistoryKey = 'game_history';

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

  /// Total accumulated errors across all collections in the current game run.
  /// If no global key exists yet (e.g., upgrading from per-collection saves),
  /// derives the initial sum from existing saved collections.
  int loadGlobalErrors(List<LiteraryCollection> collections) {
    final stored = _prefs.getInt(_globalErrorsKey);
    if (stored != null) {
      return stored.clamp(0, GlobalTomosRules.maxTotalErrors);
    }
    var sum = 0;
    for (final c in collections) {
      final p = loadProgress(c.id);
      if (p != null) {
        sum += p.totalErrors;
      }
    }
    return sum.clamp(0, GlobalTomosRules.maxTotalErrors);
  }

  Future<void> saveGlobalErrors(int totalErrors) async {
    final clamped = totalErrors.clamp(0, GlobalTomosRules.maxTotalErrors);
    await _prefs.setInt(_globalErrorsKey, clamped);
  }

  int loadGlobalTomos(List<LiteraryCollection> collections) {
    return GlobalTomosRules.tomosRemainingForErrors(
      loadGlobalErrors(collections),
    );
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

  /// Clears all collection progress and resets the global error/tomo counter
  /// for a fresh game run. Does not delete the persistent history list.
  Future<void> clearAllProgress(List<LiteraryCollection> collections) async {
    for (final c in collections) {
      await clearCollectionProgress(c.id);
    }
    await _prefs.setInt(_globalErrorsKey, 0);
  }

  /// Loads up to the last [GameHistoryEntry.maxEntries] (10) game results,
  /// ordered newest-first.
  List<GameHistoryEntry> loadHistory() {
    final raw = _prefs.getString(_gameHistoryKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(GameHistoryEntry.fromJson)
          .take(GameHistoryEntry.maxEntries)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Prepends [entry] to the persistent history and keeps at most 10 entries.
  Future<List<GameHistoryEntry>> addHistoryEntry(
    GameHistoryEntry entry,
  ) async {
    final current = loadHistory();
    final updated = [entry, ...current]
        .take(GameHistoryEntry.maxEntries)
        .toList(growable: false);
    final encoded = jsonEncode(updated.map((e) => e.toJson()).toList());
    await _prefs.setString(_gameHistoryKey, encoded);
    return updated;
  }

  Future<void> clearHistory() async {
    await _prefs.remove(_gameHistoryKey);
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
