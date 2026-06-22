import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/question_model.dart';
import '../../models/quiz_result_model.dart';
import '../../providers/providers.dart';
import 'quiz_result_screen.dart';

enum _Phase { config, loading, answering }

/// Quiz akışı: tip seçimi -> soru üretimi -> soru çözme -> sonuç.
class QuizScreen extends ConsumerStatefulWidget {
  final String documentId;
  const QuizScreen({super.key, required this.documentId});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  _Phase _phase = _Phase.config;
  final Set<QuestionType> _types = {
    QuestionType.multipleChoice,
    QuestionType.fillInBlank,
    QuestionType.classic,
  };
  int _count = 6;

  List<Question> _questions = [];
  int _index = 0;
  final Map<String, String> _answers = {}; // questionId -> answer

  Future<void> _start() async {
    setState(() => _phase = _Phase.loading);
    final repo = ref.read(dataRepositoryProvider);
    final gemini = ref.read(geminiServiceProvider);
    final doc = repo.documentById(widget.documentId);
    final content = doc?.extractedText ?? doc?.title ?? '';

    final qs = await gemini.generateQuestions(
      content: content,
      types: _types.toList(),
      count: _count,
    );
    if (!mounted) return;
    setState(() {
      _questions = qs;
      _phase = _Phase.answering;
    });
  }

  void _answer(String value) {
    _answers[_questions[_index].id] = value;
    setState(() {});
  }

  void _next() {
    if (_index < _questions.length - 1) {
      setState(() => _index++);
    } else {
      _finish();
    }
  }

  void _finish() {
    final repo = ref.read(dataRepositoryProvider);
    final user = ref.read(currentUserProvider);
    final doc = repo.documentById(widget.documentId);

    final topicScores = <String, TopicScore>{};
    var correct = 0;
    for (final q in _questions) {
      final ans = _answers[q.id] ?? '';
      final ok = q.isCorrect(ans);
      if (ok) correct++;
      final cur = topicScores[q.topic] ??
          const TopicScore(correct: 0, total: 0);
      topicScores[q.topic] = cur.add(correct: ok);
    }

    final result = QuizResult(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: user?.id ?? 'demo',
      subject: repo.mapForDocument(widget.documentId)?.subject ??
          doc?.title ??
          'Genel',
      totalQuestions: _questions.length,
      correctCount: correct,
      topicScores: topicScores,
      takenAt: DateTime.now(),
    );
    repo.addResult(result);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => QuizResultScreen(
          result: result,
          questions: _questions,
          answers: _answers,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (_phase) {
          _Phase.config => 'Quiz Ayarları',
          _Phase.loading => 'Hazırlanıyor',
          _Phase.answering => 'Soru ${_index + 1}/${_questions.length}',
        }),
      ),
      body: switch (_phase) {
        _Phase.config => _ConfigView(
            types: _types,
            count: _count,
            onToggleType: (t) => setState(() {
              if (_types.contains(t) && _types.length > 1) {
                _types.remove(t);
              } else {
                _types.add(t);
              }
            }),
            onCount: (c) => setState(() => _count = c),
            onStart: _start,
          ),
        _Phase.loading => const LoadingView(
            message: 'Yapay zeka sana özel sorular hazırlıyor...',
          ),
        _Phase.answering => _QuestionView(
            question: _questions[_index],
            selected: _answers[_questions[_index].id],
            isLast: _index == _questions.length - 1,
            onAnswer: _answer,
            onNext: _next,
          ),
      },
    );
  }
}

class _ConfigView extends StatelessWidget {
  final Set<QuestionType> types;
  final int count;
  final void Function(QuestionType) onToggleType;
  final void Function(int) onCount;
  final VoidCallback onStart;

  const _ConfigView({
    required this.types,
    required this.count,
    required this.onToggleType,
    required this.onCount,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              const Text(
                'Soru Tipleri',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 12),
              ...QuestionType.values.map((t) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _TypeRow(
                      label: t.label,
                      selected: types.contains(t),
                      onTap: () => onToggleType(t),
                    ),
                  )),
              const SizedBox(height: 24),
              const Text(
                'Soru Sayısı',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                children: [4, 6, 8, 10]
                    .map((c) => ChoiceChip(
                          label: Text('$c'),
                          selected: count == c,
                          onSelected: (_) => onCount(c),
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            16 + MediaQuery.of(context).padding.bottom,
          ),
          child: ElevatedButton.icon(
            onPressed: onStart,
            icon: const Icon(Icons.auto_awesome, size: 20),
            label: const Text('Soruları Oluştur'),
          ),
        ),
      ],
    );
  }
}

class _TypeRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TypeRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(
            selected ? Icons.check_circle : Icons.circle_outlined,
            color: selected ? AppColors.primary : AppColors.textTertiary,
          ),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _QuestionView extends StatefulWidget {
  final Question question;
  final String? selected;
  final bool isLast;
  final void Function(String) onAnswer;
  final VoidCallback onNext;

  const _QuestionView({
    required this.question,
    required this.selected,
    required this.isLast,
    required this.onAnswer,
    required this.onNext,
  });

  @override
  State<_QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends State<_QuestionView> {
  late final TextEditingController _text;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.selected ?? '');
  }

  @override
  void didUpdateWidget(covariant _QuestionView old) {
    super.didUpdateWidget(old);
    if (old.question.id != widget.question.id) {
      _text.text = widget.selected ?? '';
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final answered = (widget.selected ?? '').trim().isNotEmpty;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              AppBadge(text: '${q.type.label} • ${q.topic}'),
              const SizedBox(height: 16),
              Text(
                q.prompt,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              if (q.type == QuestionType.multipleChoice)
                ...q.options.map((o) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _OptionTile(
                        text: o,
                        selected: widget.selected == o,
                        onTap: () => widget.onAnswer(o),
                      ),
                    ))
              else
                TextField(
                  controller: _text,
                  maxLines: q.type == QuestionType.classic ? 6 : 1,
                  onChanged: widget.onAnswer,
                  decoration: InputDecoration(
                    hintText: q.type == QuestionType.fillInBlank
                        ? 'Boşluğa gelecek cevabı yaz'
                        : 'Cevabını buraya yaz',
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            16 + MediaQuery.of(context).padding.bottom,
          ),
          child: ElevatedButton(
            onPressed: answered ? widget.onNext : null,
            child: Text(widget.isLast ? 'Bitir ve Sonucu Gör' : 'Sonraki Soru'),
          ),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;
  const _OptionTile({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColors.primary : AppColors.textTertiary,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
