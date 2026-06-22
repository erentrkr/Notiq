import 'dart:convert';
import 'dart:typed_data';

import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:uuid/uuid.dart';

import '../core/config/app_config.dart';
import '../models/knowledge_map_model.dart';
import '../models/question_model.dart';

/// Bir dosya (PDF/görsel) analizinin sonucu: çıkarılan bilgi haritası,
/// belgeden okunan düz metin (soru üretiminde kullanılır) ve önerilen başlık.
typedef AnalysisResult = ({
  KnowledgeMap map,
  String extractedText,
  String suggestedTitle,
});

/// Gemini ile tüm yapay zeka işleri: içerik analizi (bilgi haritası),
/// soru üretimi, klasik cevap değerlendirme ve sesli öğretmen sohbeti.
///
/// API anahtarı yoksa ([AppConfig.hasGeminiKey] false) gerçekçi mock
/// veriler döner; böylece uygulama anahtar olmadan da uçtan uca denenebilir.
class GeminiService {
  GeminiService();

  static const _uuid = Uuid();

  GenerativeModel _model({bool json = false}) {
    return GenerativeModel(
      model: AppConfig.geminiModel,
      apiKey: AppConfig.geminiApiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        responseMimeType: json ? 'application/json' : 'text/plain',
      ),
    );
  }

  /// generateContent çağrısını geçici (retryable) hatalara karşı otomatik
  /// yeniden dener. Özellikle medya/PDF analizinde Gemini bazen
  /// "Unable to process input image. Please retry..." gibi geçici bir hata
  /// döndürür; mesajın kendisi bile yeniden denemeyi önerir.
  Future<GenerateContentResponse> _generate(
    Iterable<Content> content, {
    bool json = false,
    int maxAttempts = 3,
  }) async {
    Object? lastError;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await _model(json: json).generateContent(content);
      } catch (e) {
        lastError = e;
        final msg = e.toString().toLowerCase();
        final retryable = msg.contains('unable to process') ||
            msg.contains('please retry') ||
            msg.contains('try again') ||
            msg.contains('overloaded') ||
            msg.contains('unavailable') ||
            msg.contains('deadline') ||
            msg.contains('timeout') ||
            msg.contains('500') ||
            msg.contains('502') ||
            msg.contains('503');
        if (attempt >= maxAttempts || !retryable) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 700 * attempt));
      }
    }
    throw lastError!; // ulaşılmaz
  }

  // --------------------------------------------------------------------------
  // 1) İçerik analizi -> Bilgi haritası
  // --------------------------------------------------------------------------
  Future<KnowledgeMap> analyzeContent({
    required String documentId,
    required String content,
  }) async {
    if (!AppConfig.hasGeminiKey) {
      await _fakeDelay();
      return _mockKnowledgeMap(documentId);
    }

    final prompt = '''
Aşağıdaki ders içeriğini analiz et ve bir BİLGİ HARİTASI çıkar.
Türkçe yanıt ver. Şu JSON şemasına BİREBİR uy:

{
  "subject": "genel ders/konu adı",
  "summary": "2-3 cümlelik özet",
  "topics": [
    {
      "title": "konu başlığı",
      "subtopics": ["alt başlık 1", "alt başlık 2"],
      "keyPoints": ["önemli nokta 1", "önemli nokta 2"],
      "importance": "yüksek | orta | düşük"
    }
  ]
}

DERS İÇERİĞİ:
"""$content"""
''';

    final res = await _generate([Content.text(prompt)], json: true);
    final map = _decode(res.text);
    return KnowledgeMap(
      id: _uuid.v4(),
      documentId: documentId,
      subject: map['subject'] as String? ?? 'Ders',
      summary: map['summary'] as String? ?? '',
      topics: (map['topics'] as List<dynamic>? ?? [])
          .map((e) => KnowledgeTopic.fromMap(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.now(),
    );
  }

  // --------------------------------------------------------------------------
  // 1b) Dosya (PDF / görsel) analizi -> multimodal okuma + bilgi haritası
  // --------------------------------------------------------------------------
  /// PDF veya görsel dosyasını DOĞRUDAN Gemini'ye gönderir (multimodal).
  /// Gemini belgeyi kendisi okur; metni elle girmeye gerek kalmaz.
  /// Önerilen başlık ve belgeden çıkarılan metin de döner (soru üretimi için).
  Future<AnalysisResult> analyzeMedia({
    required String documentId,
    required Uint8List bytes,
    required String mimeType,
    String extraContext = '',
  }) async {
    if (!AppConfig.hasGeminiKey) {
      await _fakeDelay();
      final map = _mockKnowledgeMap(documentId);
      return (
        map: map,
        extractedText:
            'Demo modu: dosya içeriği okunmadı. Gerçek analiz için Gemini API '
            'anahtarı ekleyin.',
        suggestedTitle: map.subject,
      );
    }

    final prompt = '''
Ekteki belgeyi (ders notu, PDF, defter fotoğrafı veya ekran görüntüsü) OKU ve analiz et.
Türkçe yanıt ver. SADECE şu JSON şemasına BİREBİR uy:

{
  "suggestedTitle": "belgeye uygun kısa başlık",
  "subject": "genel ders/konu adı",
  "summary": "2-3 cümlelik özet",
  "extractedText": "belgedeki metnin düz/temiz transkripsiyonu (formüller dahil)",
  "topics": [
    {
      "title": "konu başlığı",
      "subtopics": ["alt başlık 1", "alt başlık 2"],
      "keyPoints": ["önemli nokta 1", "önemli nokta 2"],
      "importance": "yüksek | orta | düşük"
    }
  ]
}
${extraContext.trim().isEmpty ? '' : '\nEK BAĞLAM (öğrenci notu): "$extraContext"'}
''';

    final res = await _generate([
      Content.multi([
        TextPart(prompt),
        DataPart(mimeType, bytes),
      ]),
    ], json: true);
    final data = _decode(res.text);
    final map = KnowledgeMap(
      id: _uuid.v4(),
      documentId: documentId,
      subject: data['subject'] as String? ?? 'Ders',
      summary: data['summary'] as String? ?? '',
      topics: (data['topics'] as List<dynamic>? ?? [])
          .map((e) => KnowledgeTopic.fromMap(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.now(),
    );
    return (
      map: map,
      extractedText: data['extractedText'] as String? ?? '',
      suggestedTitle: data['suggestedTitle'] as String? ?? map.subject,
    );
  }

  // --------------------------------------------------------------------------
  // 2) Soru üretimi
  // --------------------------------------------------------------------------
  Future<List<Question>> generateQuestions({
    required String content,
    required List<QuestionType> types,
    int count = 6,
  }) async {
    if (!AppConfig.hasGeminiKey) {
      await _fakeDelay();
      return _mockQuestions(types, count);
    }

    final typeList = types.map((t) => t.name).join(', ');
    final prompt = '''
Aşağıdaki ders içeriğinden $count adet sınav sorusu üret.
Soru tipleri (type alanı bu değerlerden biri olmalı): $typeList
- multipleChoice: 4 şıklı, options doldurulmalı, correctAnswer şıkkın METNİ olmalı.
- classic: açık uçlu, options boş, correctAnswer örnek/model cevap.
- fillInBlank: prompt içinde "_____" boşluğu olsun, correctAnswer boşluğa gelecek kelime.

Türkçe yanıt ver. SADECE şu JSON dizisini döndür:
[
  {
    "type": "multipleChoice|classic|fillInBlank",
    "topic": "ait olduğu konu",
    "prompt": "soru metni",
    "options": ["A","B","C","D"],
    "correctAnswer": "doğru cevap",
    "explanation": "kısa açıklama"
  }
]

DERS İÇERİĞİ:
"""$content"""
''';

    final res = await _generate([Content.text(prompt)], json: true);
    final decoded = jsonDecode(_clean(res.text)) as List<dynamic>;
    return decoded
        .map((e) => Question.fromMap({
              ...e as Map<String, dynamic>,
              'id': _uuid.v4(),
            }))
        .toList();
  }

  // --------------------------------------------------------------------------
  // 3) Klasik cevap değerlendirme
  // --------------------------------------------------------------------------
  /// Açık uçlu (klasik) cevabı 0-100 puan ve geri bildirimle değerlendirir.
  Future<({int score, String feedback})> evaluateAnswer({
    required Question question,
    required String userAnswer,
  }) async {
    if (!AppConfig.hasGeminiKey) {
      await _fakeDelay();
      final ok = userAnswer.trim().length > 15;
      return (
        score: ok ? 75 : 40,
        feedback: ok
            ? 'Cevabın ana fikri yakalamış. Örnek cevap: ${question.correctAnswer}'
            : 'Cevabın eksik. Örnek cevap: ${question.correctAnswer}',
      );
    }

    final prompt = '''
Bir öğretmen gibi değerlendir. JSON döndür: {"score": 0-100, "feedback": "..."}.
Türkçe yaz, yapıcı ol.

SORU: ${question.prompt}
MODEL CEVAP: ${question.correctAnswer}
ÖĞRENCİ CEVABI: $userAnswer
''';
    final res = await _generate([Content.text(prompt)], json: true);
    final map = _decode(res.text);
    return (
      score: (map['score'] as num?)?.toInt() ?? 0,
      feedback: map['feedback'] as String? ?? '',
    );
  }

  // --------------------------------------------------------------------------
  // 4) Eksik konu raporu (kişisel öneri)
  // --------------------------------------------------------------------------
  Future<String> weakTopicAdvice({
    required String subject,
    required List<String> weakTopics,
  }) async {
    if (weakTopics.isEmpty) {
      return 'Harika! Belirgin bir eksik konun görünmüyor. Tekrar ederek '
          'bilgini pekiştirmeye devam et.';
    }
    if (!AppConfig.hasGeminiKey) {
      await _fakeDelay();
      return 'Şu konulara odaklanmalısın: ${weakTopics.join(", ")}. '
          'Her konu için önce özet çıkar, sonra bol soru çöz.';
    }
    final prompt = '''
Öğrencinin "$subject" dersinde zayıf olduğu konular: ${weakTopics.join(", ")}.
Bu öğrenciye 4-6 cümlelik, somut ve motive edici bir çalışma önerisi yaz. Türkçe.
''';
    final res = await _generate([Content.text(prompt)]);
    return res.text ?? '';
  }

  // --------------------------------------------------------------------------
  // 5) Sesli öğretmen sohbeti
  // --------------------------------------------------------------------------
  /// Öğretmen kişiliğiyle bir sohbet yanıtı üretir.
  Future<String> teacherReply({
    required String userMessage,
    String? topicContext,
  }) async {
    if (!AppConfig.hasGeminiKey) {
      await _fakeDelay();
      return 'Güzel bir soru! Kısaca açıklayayım: "$userMessage" konusunda '
          'önce temel tanımı anlamak önemli. İstersen bir örnekle ilerleyelim.';
    }
    final ctx = topicContext == null ? '' : 'Bağlam/konu: $topicContext\n';
    final prompt = '''
Sen sabırlı, sıcak ve net anlatan bir öğretmensin. Öğrenciyle sesli konuşuyorsun,
bu yüzden kısa (3-5 cümle), anlaşılır ve konuşma diliyle yanıt ver. Türkçe.
$ctx
Öğrenci: $userMessage
Öğretmen:''';
    final res = await _generate([Content.text(prompt)]);
    return res.text ?? '';
  }

  // --------------------------------------------------------------------------
  // Yardımcılar
  // --------------------------------------------------------------------------
  Map<String, dynamic> _decode(String? text) {
    return jsonDecode(_clean(text)) as Map<String, dynamic>;
  }

  /// Modelin bazen eklediği ```json çitlerini temizler.
  String _clean(String? text) {
    var t = (text ?? '').trim();
    if (t.startsWith('```')) {
      t = t.replaceFirst(RegExp(r'^```[a-zA-Z]*'), '').trim();
      if (t.endsWith('```')) t = t.substring(0, t.length - 3).trim();
    }
    return t;
  }

  Future<void> _fakeDelay() =>
      Future<void>.delayed(const Duration(milliseconds: 900));

  KnowledgeMap _mockKnowledgeMap(String documentId) => KnowledgeMap(
        id: _uuid.v4(),
        documentId: documentId,
        subject: 'Hücre Biyolojisi',
        summary:
            'Hücrenin yapısı, organeller ve temel yaşamsal süreçler ele alınır. '
            'Prokaryot ve ökaryot hücreler arasındaki farklar vurgulanır.',
        topics: const [
          KnowledgeTopic(
            title: 'Hücre Zarı ve Taşıma',
            subtopics: ['Difüzyon', 'Osmoz', 'Aktif Taşıma'],
            keyPoints: [
              'Hücre zarı seçici geçirgendir',
              'Aktif taşıma enerji (ATP) gerektirir',
            ],
            importance: 'yüksek',
          ),
          KnowledgeTopic(
            title: 'Organeller',
            subtopics: ['Mitokondri', 'Ribozom', 'Endoplazmik Retikulum'],
            keyPoints: [
              'Mitokondri enerji üretiminin merkezidir',
              'Ribozom protein sentezler',
            ],
            importance: 'yüksek',
          ),
          KnowledgeTopic(
            title: 'Prokaryot vs Ökaryot',
            subtopics: ['Çekirdek', 'Zarlı organel'],
            keyPoints: ['Prokaryotlarda çekirdek zarı yoktur'],
            importance: 'orta',
          ),
        ],
        createdAt: DateTime.now(),
      );

  List<Question> _mockQuestions(List<QuestionType> types, int count) {
    final pool = <Question>[
      Question(
        id: _uuid.v4(),
        type: QuestionType.multipleChoice,
        topic: 'Organeller',
        prompt: 'Hücrede enerji üretiminden sorumlu organel hangisidir?',
        options: const ['Ribozom', 'Mitokondri', 'Golgi', 'Lizozom'],
        correctAnswer: 'Mitokondri',
        explanation: 'Mitokondri ATP üretiminin gerçekleştiği organeldir.',
      ),
      Question(
        id: _uuid.v4(),
        type: QuestionType.fillInBlank,
        topic: 'Hücre Zarı ve Taşıma',
        prompt: 'Enerji harcanarak yapılan taşımaya _____ taşıma denir.',
        correctAnswer: 'aktif',
        explanation: 'Aktif taşıma ATP gerektirir.',
      ),
      Question(
        id: _uuid.v4(),
        type: QuestionType.classic,
        topic: 'Prokaryot vs Ökaryot',
        prompt: 'Prokaryot ve ökaryot hücreler arasındaki temel farkı açıklayın.',
        correctAnswer:
            'Ökaryot hücrelerde zarla çevrili çekirdek ve organeller bulunurken '
            'prokaryotlarda bulunmaz.',
        explanation: 'Çekirdek zarının varlığı temel ayrımdır.',
      ),
      Question(
        id: _uuid.v4(),
        type: QuestionType.multipleChoice,
        topic: 'Hücre Zarı ve Taşıma',
        prompt: 'Suyun yarı geçirgen zardan geçişine ne ad verilir?',
        options: const ['Difüzyon', 'Osmoz', 'Aktif taşıma', 'Endositoz'],
        correctAnswer: 'Osmoz',
        explanation: 'Osmoz, suyun yoğunluk farkına göre hareketidir.',
      ),
    ];
    final filtered = pool.where((q) => types.contains(q.type)).toList();
    final base = filtered.isEmpty ? pool : filtered;
    return List.generate(count, (i) => base[i % base.length]);
  }
}
