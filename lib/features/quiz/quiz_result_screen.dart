import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/question_model.dart';
import '../../models/quiz_result_model.dart';
import '../../providers/providers.dart';

/// Quiz sonucu: skor, konu bazlı performans, eksik konu raporu ve
/// Gemini'den kişisel çalışma önerisi.
class QuizResultScreen extends ConsumerStatefulWidget {
  final QuizResult result;
  final List<Question> questions;
  final Map<String, String> answers;

  const QuizResultScreen({
    super.key,
    required this.result,
    required this.questions,
    required this.answers,
  });

  @override
  ConsumerState<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends ConsumerState<QuizResultScreen> {
  String? _advice;

  @override
  void initState() {
    super.initState();
    _loadAdvice();
  }

  Future<void> _loadAdvice() async {
    final gemini = ref.read(geminiServiceProvider);
    final advice = await gemini.weakTopicAdvice(
      subject: widget.result.subject,
      weakTopics: widget.result.weakTopics(),
    );
    if (mounted) setState(() => _advice = advice);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final pct = (r.successRate * 100).round();
    final weak = r.weakTopics();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sonuç'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => context.go('/home'),
            child: const Text('Bitir'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _ScoreHeader(pct: pct, correct: r.correctCount, total: r.totalQuestions),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Konu Bazlı Performans'),
          const SizedBox(height: 12),
          ...r.topicScores.entries.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _TopicBar(
                  topic: e.key,
                  score: e.value,
                ),
              )),
          const SizedBox(height: 12),

          // Eksik konu raporu
          const SectionHeader(title: 'Eksik Konu Raporu'),
          const SizedBox(height: 12),
          if (weak.isEmpty)
            AppCard(
              color: AppColors.successSoft,
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: AppColors.success),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Belirgin bir eksiğin yok. Tebrikler!',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            )
          else
            AppCard(
              color: AppColors.warningSoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.flag_outlined, color: AppColors.warning),
                      SizedBox(width: 8),
                      Text(
                        'Daha çok çalışman gereken konular',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: weak
                        .map((t) => AppBadge(
                              text: t,
                              color: AppColors.warning,
                              background: Colors.white,
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // Kişisel öneri (Gemini)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome,
                        color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Kişisel Çalışma Önerisi',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_advice == null)
                  const Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 10),
                      Text('Öneri hazırlanıyor...',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ],
                  )
                else
                  Text(
                    _advice!,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          OutlinedButton.icon(
            onPressed: () => context.push('/voice'),
            icon: const Icon(Icons.record_voice_over_outlined, size: 20),
            label: const Text('Sesli Öğretmenle Tekrar Et'),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => context.push('/performance'),
            icon: const Icon(Icons.insights_outlined, size: 20),
            label: const Text('Genel Performansı Gör'),
          ),
        ],
      ),
    );
  }
}

class _ScoreHeader extends StatelessWidget {
  final int pct;
  final int correct;
  final int total;
  const _ScoreHeader({
    required this.pct,
    required this.correct,
    required this.total,
  });

  Color get _color => pct >= 75
      ? AppColors.success
      : pct >= 50
          ? AppColors.warning
          : AppColors.error;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: pct / 100,
                    strokeWidth: 9,
                    backgroundColor: AppColors.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation(_color),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '%$pct',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: _color,
                      ),
                    ),
                    Text(
                      '$correct / $total',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            pct >= 75
                ? 'Harika iş çıkardın!'
                : pct >= 50
                    ? 'İyi gidiyorsun, biraz daha çalış.'
                    : 'Bu konuları tekrar etmelisin.',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _TopicBar extends StatelessWidget {
  final String topic;
  final TopicScore score;
  const _TopicBar({required this.topic, required this.score});

  @override
  Widget build(BuildContext context) {
    final rate = score.rate;
    final color = rate >= 0.6 ? AppColors.success : AppColors.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                topic,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${score.correct}/${score.total}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: rate,
            minHeight: 8,
            backgroundColor: AppColors.surfaceMuted,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
