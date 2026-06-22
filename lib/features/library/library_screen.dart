import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/document_model.dart';
import '../../providers/providers.dart';

/// Kütüphane: yüklenen tüm içerikler ve bilgi haritaları.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(documentsProvider).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kütüphane'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/upload'),
          ),
        ],
      ),
      body: docs.isEmpty
          ? EmptyState(
              icon: Icons.folder_outlined,
              title: 'Kütüphanen boş',
              subtitle: 'Yüklediğin içerikler ve bilgi haritaları burada görünür.',
              action: ElevatedButton.icon(
                onPressed: () => context.push('/upload'),
                icon: const Icon(Icons.add, size: 20),
                label: const Text('İçerik Yükle'),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _LibraryTile(doc: docs[i]),
            ),
    );
  }
}

class _LibraryTile extends ConsumerWidget {
  final StudyDocument doc;
  const _LibraryTile({required this.doc});

  IconData get _icon => switch (doc.type) {
        DocType.pdf => Icons.picture_as_pdf_outlined,
        DocType.image => Icons.image_outlined,
        DocType.note => Icons.description_outlined,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final map = ref.watch(dataRepositoryProvider).mapForDocument(doc.id);
    return AppCard(
      onTap: () => context.push('/document/${doc.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_icon, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      map?.subject ?? doc.type.label,
                      style: const TextStyle(
                        color: AppColors.textTertiary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textTertiary),
            ],
          ),
          if (map != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: map.topics
                  .take(3)
                  .map((t) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          t.title,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}
