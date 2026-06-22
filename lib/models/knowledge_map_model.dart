/// Bilgi haritası: yüklenen içerikten çıkarılan konu/alt başlık ağacı.
class KnowledgeMap {
  final String id;
  final String documentId;
  final String subject; // Ders / genel konu
  final String summary;
  final List<KnowledgeTopic> topics;
  final DateTime createdAt;

  const KnowledgeMap({
    required this.id,
    required this.documentId,
    required this.subject,
    required this.summary,
    required this.topics,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'documentId': documentId,
        'subject': subject,
        'summary': summary,
        'topics': topics.map((t) => t.toMap()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory KnowledgeMap.fromMap(Map<String, dynamic> map) => KnowledgeMap(
        id: map['id'] as String? ?? '',
        documentId: map['documentId'] as String? ?? '',
        subject: map['subject'] as String? ?? 'Konu',
        summary: map['summary'] as String? ?? '',
        topics: (map['topics'] as List<dynamic>? ?? [])
            .map((e) => KnowledgeTopic.fromMap(e as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Tek bir konu başlığı ve içerdiği önemli noktalar / alt başlıklar.
class KnowledgeTopic {
  final String title;
  final List<String> subtopics;
  final List<String> keyPoints;
  final String importance; // 'yüksek' | 'orta' | 'düşük'

  const KnowledgeTopic({
    required this.title,
    this.subtopics = const [],
    this.keyPoints = const [],
    this.importance = 'orta',
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'subtopics': subtopics,
        'keyPoints': keyPoints,
        'importance': importance,
      };

  factory KnowledgeTopic.fromMap(Map<String, dynamic> map) => KnowledgeTopic(
        title: map['title'] as String? ?? '',
        subtopics: (map['subtopics'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        keyPoints: (map['keyPoints'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        importance: map['importance'] as String? ?? 'orta',
      );
}
