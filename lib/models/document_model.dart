/// Yüklenen içerik türü.
enum DocType { pdf, image, note }

extension DocTypeX on DocType {
  String get label => switch (this) {
        DocType.pdf => 'PDF',
        DocType.image => 'Görsel',
        DocType.note => 'Not',
      };
}

/// Analiz durumu.
enum AnalysisStatus { pending, analyzing, completed, failed }

/// Yüklenen bir ders içeriği (PDF / ders notu / ekran görüntüsü / defter fotoğrafı).
class StudyDocument {
  final String id;
  final String userId;
  final String title;
  final DocType type;
  final String? fileUrl;
  final String? extractedText;
  final AnalysisStatus status;
  final DateTime createdAt;

  const StudyDocument({
    required this.id,
    required this.userId,
    required this.title,
    required this.type,
    this.fileUrl,
    this.extractedText,
    this.status = AnalysisStatus.pending,
    required this.createdAt,
  });

  StudyDocument copyWith({
    String? title,
    String? extractedText,
    AnalysisStatus? status,
    String? fileUrl,
  }) {
    return StudyDocument(
      id: id,
      userId: userId,
      title: title ?? this.title,
      type: type,
      fileUrl: fileUrl ?? this.fileUrl,
      extractedText: extractedText ?? this.extractedText,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'title': title,
        'type': type.name,
        'fileUrl': fileUrl,
        'extractedText': extractedText,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory StudyDocument.fromMap(Map<String, dynamic> map) => StudyDocument(
        id: map['id'] as String,
        userId: map['userId'] as String? ?? '',
        title: map['title'] as String? ?? 'İçerik',
        type: DocType.values.firstWhere(
          (e) => e.name == map['type'],
          orElse: () => DocType.note,
        ),
        fileUrl: map['fileUrl'] as String?,
        extractedText: map['extractedText'] as String?,
        status: AnalysisStatus.values.firstWhere(
          (e) => e.name == map['status'],
          orElse: () => AnalysisStatus.pending,
        ),
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
