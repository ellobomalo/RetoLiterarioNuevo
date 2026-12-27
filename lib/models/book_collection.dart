/// Represents a literary work and its author loaded from a JSON collection.
class BookEntry {
  const BookEntry({required this.titulo, required this.autor});

  factory BookEntry.fromJson(Map<String, dynamic> json) {
    return BookEntry(
      titulo: (json['titulo'] as String? ?? '').trim(),
      autor: (json['autor'] as String? ?? '').trim(),
    );
  }

  final String titulo;
  final String autor;
}

/// Metadata for a literary trivia collection.
class LiteraryCollection {
  const LiteraryCollection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetPath,
  });

  final String id;
  final String title;
  final String subtitle;
  final String assetPath;

  static const List<LiteraryCollection> all = [
    LiteraryCollection(
      id: 'literatura_universal',
      title: 'Literatura Universal',
      subtitle: 'Clásicos y grandes obras del mundo',
      assetPath: 'assets/literatura_universal.json',
    ),
    LiteraryCollection(
      id: 'latinoamericana',
      title: 'Literatura Latinoamericana',
      subtitle: 'Voces fundamentales del continente',
      assetPath: 'assets/Latinoamericana.json',
    ),
    LiteraryCollection(
      id: 'literatura_argentina',
      title: 'Literatura Argentina',
      subtitle: 'Autores y novelas esenciales del país',
      assetPath: 'assets/Literatura_argentina.json',
    ),
  ];
}

/// Represents a multiple-choice question generated from a [BookEntry].
class QuizQuestion {
  const QuizQuestion({
    required this.titulo,
    required this.correctAutor,
    required this.options,
  });

  final String titulo;
  final String correctAutor;
  final List<String> options;
}

/// Persistent progress for a single [LiteraryCollection].
class CollectionProgress {
  const CollectionProgress({
    required this.collectionId,
    required this.score,
    required this.totalErrors,
    required this.errorsInTomo,
    required this.tomos,
    required this.currentIndex,
    required this.totalQuestions,
    required this.questionOrder,
  });

  factory CollectionProgress.initial({
    required String collectionId,
    required int totalQuestions,
    required List<int> questionOrder,
  }) {
    return CollectionProgress(
      collectionId: collectionId,
      score: 0,
      totalErrors: 0,
      errorsInTomo: 0,
      tomos: maxTomos,
      currentIndex: 0,
      totalQuestions: totalQuestions,
      questionOrder: questionOrder,
    );
  }

  factory CollectionProgress.fromJson(Map<String, dynamic> json) {
    final rawOrder = json['questionOrder'] as List<dynamic>? ?? const [];
    return CollectionProgress(
      collectionId: json['collectionId'] as String? ?? '',
      score: (json['score'] as num?)?.toInt() ?? 0,
      totalErrors: (json['totalErrors'] as num?)?.toInt() ?? 0,
      errorsInTomo: (json['errorsInTomo'] as num?)?.toInt() ?? 0,
      tomos: (json['tomos'] as num?)?.toInt() ?? maxTomos,
      currentIndex: (json['currentIndex'] as num?)?.toInt() ?? 0,
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 0,
      questionOrder: rawOrder.map((e) => (e as num).toInt()).toList(),
    );
  }

  static const int maxTomos = 5;
  static const int errorsPerTomo = 5;

  final String collectionId;
  final int score;
  final int totalErrors;
  final int errorsInTomo;
  final int tomos;
  final int currentIndex;
  final int totalQuestions;
  final List<int> questionOrder;

  bool get isCompleted => totalQuestions > 0 && currentIndex >= totalQuestions;
  bool get isGameOver => tomos <= 0 && !isCompleted;
  bool get hasStarted =>
      currentIndex > 0 || totalErrors > 0 || tomos < maxTomos;

  Map<String, dynamic> toJson() => {
        'collectionId': collectionId,
        'score': score,
        'totalErrors': totalErrors,
        'errorsInTomo': errorsInTomo,
        'tomos': tomos,
        'currentIndex': currentIndex,
        'totalQuestions': totalQuestions,
        'questionOrder': questionOrder,
      };

  CollectionProgress copyWith({
    int? score,
    int? totalErrors,
    int? errorsInTomo,
    int? tomos,
    int? currentIndex,
    int? totalQuestions,
    List<int>? questionOrder,
  }) {
    return CollectionProgress(
      collectionId: collectionId,
      score: score ?? this.score,
      totalErrors: totalErrors ?? this.totalErrors,
      errorsInTomo: errorsInTomo ?? this.errorsInTomo,
      tomos: tomos ?? this.tomos,
      currentIndex: currentIndex ?? this.currentIndex,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      questionOrder: questionOrder ?? this.questionOrder,
    );
  }
}
