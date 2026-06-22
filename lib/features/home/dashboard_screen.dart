import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/document_model.dart';
import '../../providers/providers.dart';

/// Ana sayfa: karşılama, hızlı eylemler, son içerikler ve özet.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final docs = ref.watch(documentsProvider).valueOrNull ?? const [];
    final results = ref.watch(resultsProvider).valueOrNull ?? const [];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Merhaba 👋',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.name ?? 'Öğrenci',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                _AvatarButton(
                  name: user?.name ?? 'Ö',
                  onTap: () => context.go('/profile'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Öne çıkan yükleme kartı
            _UploadHero(onTap: () => context.push('/upload')),
            const SizedBox(height: 24),

            // Hızlı eylemler
            const SectionHeader(title: 'Hızlı Erişim'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.account_tree_outlined,
                    label: 'Bilgi Haritaları',
                    onTap: () => context.go('/library'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.insights_outlined,
                    label: 'Performans',
                    onTap: () => context.push('/performance'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.record_voice_over_outlined,
                    label: 'Sesli Öğretmen',
                    onTap: () => context.push('/voice'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.forum_outlined,
                    label: 'Topluluk',
                    onTap: () => context.go('/community'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Özet istatistik
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    value: '${docs.length}',
                    label: 'İçerik',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    value: '${results.length}',
                    label: 'Çözülen Quiz',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    value: results.isEmpty
                        ? '—'
                        : '%${(results.map((r) => r.successRate).reduce((a, b) => a + b) / results.length * 100).round()}',
                    label: 'Başarı',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Son içerikler
            SectionHeader(
              title: 'Son İçeriklerin',
              action: docs.isEmpty ? null : 'Tümü',
              onAction: () => context.go('/library'),
            ),
            const SizedBox(height: 12),
            if (docs.isEmpty)
              const _EmptyDocs()
            else
              ...docs.take(3).map(
                    (d) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DocTile(doc: d),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _UploadHero extends StatelessWidget {
  final VoidCallback onTap;
  const _UploadHero({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.primarySoft,
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.add, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'İçerik Yükle',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'PDF, ders notu veya fotoğraf yükle, analiz başlasın.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textTertiary),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  final String name;
  final VoidCallback onTap;
  const _AvatarButton({required this.name, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'Ö',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  final StudyDocument doc;
  const _DocTile({required this.doc});

  IconData get _icon => switch (doc.type) {
        DocType.pdf => Icons.picture_as_pdf_outlined,
        DocType.image => Icons.image_outlined,
        DocType.note => Icons.description_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/document/${doc.id}'),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_icon, color: AppColors.textSecondary, size: 22),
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
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  doc.type.label,
                  style: const TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          _StatusChip(status: doc.status),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final AnalysisStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (text, color, bg) = switch (status) {
      AnalysisStatus.completed => ('Hazır', AppColors.success, AppColors.successSoft),
      AnalysisStatus.analyzing => ('Analiz', AppColors.warning, AppColors.warningSoft),
      AnalysisStatus.failed => ('Hata', AppColors.error, AppColors.errorSoft),
      AnalysisStatus.pending => ('Bekliyor', AppColors.textSecondary, AppColors.surfaceMuted),
    };
    return AppBadge(text: text, color: color, background: bg);
  }
}

class _EmptyDocs extends StatelessWidget {
  const _EmptyDocs();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/upload'),
      child: const Row(
        children: [
          Icon(Icons.upload_file_outlined, color: AppColors.textTertiary),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Henüz içerik yok. İlk notunu yükleyerek başla.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
