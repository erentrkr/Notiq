import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/knowledge_map_model.dart';
import '../../providers/providers.dart';

/// Bir içeriğin bilgi haritası: ders, özet, konular, alt başlıklar, önemli
/// noktalar. Buradan quiz başlatılabilir.
class KnowledgeMapScreen extends ConsumerWidget {
  final String documentId;
  const KnowledgeMapScreen({super.key, required this.documentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(dataRepositoryProvider);
    final doc = repo.documentById(documentId);
    final map = repo.mapForDocument(documentId);

    return Scaffold(
      appBar: AppBar(
        title: Text(doc?.title ?? 'Bilgi Haritası'),
      ),
      body: map == null
          ? const EmptyState(
              icon: Icons.account_tree_outlined,
              title: 'Bilgi haritası bulunamadı',
              subtitle: 'Bu içerik için analiz tamamlanmamış olabilir.',
            )
          : _MapBody(map: map, documentId: documentId),
    );
  }
}

class _MapBody extends StatelessWidget {
  final KnowledgeMap map;
  final String documentId;
  const _MapBody({required this.map, required this.documentId});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              AppBadge(text: map.subject),
              const SizedBox(height: 14),
              const Text(
                'Özet',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                map.summary,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Konular',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  Text(
                    '${map.topics.length} başlık',
                    style: const TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...map.topics.map((t) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TopicCard(topic: t),
                  )),
            ],
          ),
        ),
        _BottomBar(documentId: documentId),
      ],
    );
  }
}

class _TopicCard extends StatelessWidget {
  final KnowledgeTopic topic;
  const _TopicCard({required this.topic});

  (Color, Color) get _importanceColors => switch (topic.importance) {
        'yüksek' => (AppColors.error, AppColors.errorSoft),
        'düşük' => (AppColors.textSecondary, AppColors.surfaceMuted),
        _ => (AppColors.warning, AppColors.warningSoft),
      };

  @override
  Widget build(BuildContext context) {
    final (c, bg) = _importanceColors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  topic.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              AppBadge(text: topic.importance, color: c, background: bg),
            ],
          ),
          if (topic.subtopics.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: topic.subtopics
                  .map((s) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(s,
                            style: const TextStyle(fontSize: 12.5)),
                      ))
                  .toList(),
            ),
          ],
          if (topic.keyPoints.isNotEmpty) ...[
            const SizedBox(height: 14),
            ...topic.keyPoints.map((k) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 6, right: 8),
                        child: Icon(Icons.circle,
                            size: 6, color: AppColors.primary),
                      ),
                      Expanded(
                        child: Text(
                          k,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final String documentId;
  const _BottomBar({required this.documentId});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => context.push('/voice'),
              icon: const Icon(Icons.record_voice_over_outlined, size: 20),
              label: const Text('Sesli Anlat'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => context.push('/quiz/$documentId'),
              icon: const Icon(Icons.quiz_outlined, size: 20),
              label: const Text('Soru Çöz'),
            ),
          ),
        ],
      ),
    );
  }
}
