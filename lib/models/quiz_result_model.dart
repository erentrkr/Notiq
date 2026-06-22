/// Bir quiz oturumunun sonucu; performans/eksik konu analizinin kaynağı.
class QuizResult {
  final String id;
  final String userId;
  final String subject;
  final int totalQuestions;
  final int correctCount;
  final Map<String, TopicScore> topicScores; // konu -> skor
  final DateTime takenAt;

  const QuizResult({
    required this.id,
    required this.userId,
    required this.subject,
    required this.totalQuestions,
    required this.correctCount,
    required this.topicScores,
    required this.takenAt,
  });

  double get successRate =>
      totalQuestions == 0 ? 0 : correctCount / totalQuestions;

  /// Başarı oranı eşiğin altında kalan (zayıf) konular.
  List<String> weakTopics({double threshold = 0.6}) {
    final list = topicScores.entries
        .where((e) => e.value.rate < threshold)
        .map((e) => e.key)
        .toList();
    return list;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'subject': subject,
        'totalQuestions': totalQuestions,
        'correctCount': correctCount,
        'topicScores':
            topicScores.map((k, v) => MapEntry(k, v.toMap())),
        'takenAt': takenAt.toIso8601String(),
      };

  factory QuizResult.fromMap(Map<String, dynamic> map) => QuizResult(
        id: map['id'] as String? ?? '',
        userId: map['userId'] as String? ?? '',
        subject: map['subject'] as String? ?? 'Genel',
        totalQuestions: map['totalQuestions'] as int? ?? 0,
        correctCount: map['correctCount'] as int? ?? 0,
        topicScores: (map['topicScores'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, TopicScore.fromMap(v as Map<String, dynamic>)),
        ),
        takenAt: DateTime.tryParse(map['takenAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Bir konudaki doğru/toplam istatistiği.
class TopicScore {
  final int correct;
  final int total;

  const TopicScore({required this.correct, required this.total});

  double get rate => total == 0 ? 0 : correct / total;

  TopicScore add({required bool correct}) => TopicScore(
        correct: this.correct + (correct ? 1 : 0),
        total: total + 1,
      );

  Map<String, dynamic> toMap() => {'correct': correct, 'total': total};

  factory TopicScore.fromMap(Map<String, dynamic> map) => TopicScore(
        correct: map['correct'] as int? ?? 0,
        total: map['total'] as int? ?? 0,
      );
}
