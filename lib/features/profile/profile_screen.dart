import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../providers/providers.dart';

/// Profil: kullanıcı bilgisi, özet istatistik, ayar/menü ve çıkış.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final docs = ref.watch(documentsProvider).valueOrNull ?? const [];
    final results = ref.watch(resultsProvider).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    (user?.name.isNotEmpty ?? false)
                        ? user!.name[0].toUpperCase()
                        : 'Ö',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  user?.name ?? 'Öğrenci',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user?.email ?? '',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _StatBox(value: '${docs.length}', label: 'İçerik'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatBox(value: '${results.length}', label: 'Quiz'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatBox(
                  value: results.isEmpty
                      ? '—'
                      : '%${(results.map((r) => r.successRate).reduce((a, b) => a + b) / results.length * 100).round()}',
                  label: 'Başarı',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _MenuItem(
            icon: Icons.insights_outlined,
            label: 'Performans Raporum',
            onTap: () => context.push('/performance'),
          ),
          _MenuItem(
            icon: Icons.record_voice_over_outlined,
            label: 'Sesli Öğretmen',
            onTap: () => context.push('/voice'),
          ),
          _MenuItem(
            icon: Icons.folder_outlined,
            label: 'Kütüphanem',
            onTap: () => context.go('/library'),
          ),
          _MenuItem(
            icon: Icons.notifications_outlined,
            label: 'Bildirimler',
            onTap: () {},
          ),
          _MenuItem(
            icon: Icons.help_outline,
            label: 'Yardım & Destek',
            onTap: () {},
          ),
          const SizedBox(height: 16),
          if (!AppConfig.useFirebase)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 18, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Demo modu aktif. Firebase ve Gemini anahtarı '
                      'eklendiğinde tüm veriler buluta kaydedilir.'
                      '${AppConfig.hasGeminiKey ? "" : " (Gemini anahtarı tanımlı değil)"}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(authServiceProvider).signOut();
              if (context.mounted) context.go('/login');
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.errorSoft),
            ),
            icon: const Icon(Icons.logout, size: 20),
            label: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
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

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
