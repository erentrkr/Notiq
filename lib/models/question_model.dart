/// Soru tipi: çoktan seçmeli, klasik (açık uçlu), boşluk doldurma.
enum QuestionType { multipleChoice, classic, fillInBlank }

extension QuestionTypeX on QuestionType {
  String get label => switch (this) {
        QuestionType.multipleChoice => 'Çoktan Seçmeli',
        QuestionType.classic => 'Klasik',
        QuestionType.fillInBlank => 'Boşluk Doldurma',
      };
}

/// Üretilmiş sınav sorusu.
class Question {
  final String id;
  final QuestionType type;
  final String topic; // Hangi konuya ait (eksik analiz için)
  final String prompt; // Soru metni
  final List<String> options; // Çoktan seçmeli için şıklar
  final String correctAnswer; // Doğru cevap / şık metni / boşluk cevabı
  final String explanation; // Açıklama (öğretmen modu için)

  const Question({
    required this.id,
    required this.type,
    required this.topic,
    required this.prompt,
    this.options = const [],
    required this.correctAnswer,
    this.explanation = '',
  });

  /// Verilen cevabın doğruluğunu (büyük/küçük harf ve boşluk toleranslı) kontrol eder.
  bool isCorrect(String answer) {
    String norm(String s) => s.trim().toLowerCase();
    return norm(answer) == norm(correctAnswer);
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'topic': topic,
        'prompt': prompt,
        'options': options,
        'correctAnswer': correctAnswer,
        'explanation': explanation,
      };

  factory Question.fromMap(Map<String, dynamic> map) => Question(
        id: map['id'] as String? ?? '',
        type: QuestionType.values.firstWhere(
          (e) => e.name == map['type'],
          orElse: () => QuestionType.multipleChoice,
        ),
        topic: map['topic'] as String? ?? 'Genel',
        prompt: map['prompt'] as String? ?? '',
        options: (map['options'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        correctAnswer: map['correctAnswer'] as String? ?? '',
        explanation: map['explanation'] as String? ?? '',
      );
}
