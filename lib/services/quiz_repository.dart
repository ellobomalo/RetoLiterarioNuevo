import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/book_collection.dart';

/// Loads book entries from JSON assets and builds multiple-choice questions.
class QuizRepository {
  QuizRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  /// Loads and validates all entries from [collection.assetPath].
  Future<List<BookEntry>> loadCollection(LiteraryCollection collection) async {
    final rawJson = await _bundle.loadString(collection.assetPath);
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    final entries = decoded
        .whereType<Map<String, dynamic>>()
        .map(BookEntry.fromJson)
        .where((e) => e.titulo.isNotEmpty && e.autor.isNotEmpty)
        .toList();

    if (entries.isEmpty) {
      throw FormatException(
        'La colección "${collection.title}" no contiene obras válidas.',
      );
    }
    return entries;
  }
}

/// Builds a [QuizQuestion] for the entry at [entryIndex] in [entries]
/// with [optionCount] unique author choices (3 by default).
QuizQuestion buildQuestionForEntry(
  List<BookEntry> entries,
  int entryIndex, {
  int optionCount = 3,
  Random? random,
}) {
  final rng = random ?? Random();
  final entry = entries[entryIndex];
  final allAuthors = entries.map((e) => e.autor).toSet().toList();
  final distractors = allAuthors
      .where((author) => author != entry.autor)
      .toList()
    ..shuffle(rng);

  final options = <String>[
    entry.autor,
    ...distractors.take(optionCount - 1),
  ]..shuffle(rng);

  return QuizQuestion(
    titulo: entry.titulo,
    correctAutor: entry.autor,
    options: options,
  );
}

/// Builds shuffled multiple-choice questions for all [entries].
List<QuizQuestion> buildQuizQuestions(
  List<BookEntry> entries, {
  int optionCount = 3,
  Random? random,
}) {
  final rng = random ?? Random();
  final indices = List<int>.generate(entries.length, (i) => i)..shuffle(rng);
  return indices
      .map(
        (i) => buildQuestionForEntry(
          entries,
          i,
          optionCount: optionCount,
          random: rng,
        ),
      )
      .toList();
}

/// Generates a shuffled list of indices `0..count-1`.
List<int> generateShuffledOrder(int count, {Random? random}) {
  final rng = random ?? Random();
  return List<int>.generate(count, (i) => i)..shuffle(rng);
}
