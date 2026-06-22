import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/quiz_result_model.dart';
import '../../providers/providers.dart';

/// Performans raporu: genel başarı, konu hakimiyeti grafiği, eksik konular,
/// quiz geçmişi.
class PerformanceScreen extends ConsumerWidget {
  const PerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(resultsProvider).valueOrNull ?? const [];
    final repo = ref.watch(dataRepositoryProvider);
    final topicScores = repo.aggregateTopicScores();

    return Scaffold(
      appBar: AppBar(title: const Text('Performans')),
      body: results.isEmpty
          ? const EmptyState(
              icon: Icons.insights_outlined,
              title: 'Henüz veri yok',
              subtitle: 'Quiz çözdükçe performans analizin burada oluşur.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                _OverallCard(results: results),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Konu Hakimiyeti'),
                const SizedBox(height: 12),
                _TopicChart(topicScores: topicScores),
                const SizedBox(height: 24),
                _WeakTopics(topicScores: topicScores),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Quiz Geçmişi'),
                const SizedBox(height: 12),
                ...results.map((r) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _HistoryTile(result: r),
                    )),
              ],
            ),
    );
  }
}

class _OverallCard extends StatelessWidget {
  final List<QuizResult> results;
  const _OverallCard({required this.results});

  @override
  Widget build(BuildContext context) {
    final avg =
        results.map((r) => r.successRate).reduce((a, b) => a + b) /
            results.length;
    final totalQ = results.fold<int>(0, (s, r) => s + r.totalQuestions);
    final totalCorrect = results.fold<int>(0, (s, r) => s + r.correctCount);

    return AppCard(
      color: AppColors.primarySoft,
      child: Row(
        children: [
          Expanded(
            child: _Metric(value: '%${(avg * 100).round()}', label: 'Ortalama Başarı'),
          ),
          Container(width: 1, height: 40, color: AppColors.border),
          Expanded(
            child: _Metric(value: '${results.length}', label: 'Quiz'),
          ),
          Container(width: 1, height: 40, color: AppColors.border),
          Expanded(
            child: _Metric(value: '$totalCorrect/$totalQ', label: 'Doğru'),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String value;
  final String label;
  const _Metric({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}

class _TopicChart extends StatelessWidget {
  final Map<String, TopicScore> topicScores;
  const _TopicChart({required this.topicScores});

  @override
  Widget build(BuildContext context) {
    final entries = topicScores.entries.toList();
    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    return AppCard(
      child: SizedBox(
        height: 200,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: 100,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: 25,
              getDrawingHorizontalLine: (_) =>
                  const FlLine(color: AppColors.divider, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: 25,
                  getTitlesWidget: (v, _) => Text(
                    '${v.toInt()}',
                    style: const TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 36,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= entries.length) {
                      return const SizedBox.shrink();
                    }
                    final name = entries[i].key;
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        name.length > 8 ? '${name.substring(0, 7)}…' : name,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < entries.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: entries[i].value.rate * 100,
                      width: 20,
                      borderRadius: BorderRadius.circular(6),
                      color: entries[i].value.rate >= 0.6
                          ? AppColors.success
                          : AppColors.error,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeakTopics extends StatelessWidget {
  final Map<String, TopicScore> topicScores;
  const _WeakTopics({required this.topicScores});

  @override
  Widget build(BuildContext context) {
    final weak = topicScores.entries
        .where((e) => e.value.rate < 0.6)
        .map((e) => e.key)
        .toList();
    if (weak.isEmpty) return const SizedBox.shrink();

    return AppCard(
      color: AppColors.warningSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.priority_high, color: AppColors.warning, size: 20),
              SizedBox(width: 8),
              Text(
                'Öncelikli Çalışman Gerekenler',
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
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final QuizResult result;
  const _HistoryTile({required this.result});

  @override
  Widget build(BuildContext context) {
    final pct = (result.successRate * 100).round();
    final color = pct >= 60 ? AppColors.success : AppColors.error;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              '%$pct',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.subject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${result.correctCount}/${result.totalQuestions} doğru • '
                  '${DateFormat('d MMM, HH:mm', 'tr').format(result.takenAt)}',
                  style: const TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
