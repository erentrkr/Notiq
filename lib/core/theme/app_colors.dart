import 'package:flutter/material.dart';

/// Sade, beyaz ağırlıklı, minimal renk paleti.
/// Gradient veya göz yoran renk geçişleri kullanılmaz.
class AppColors {
  AppColors._();

  // Tek, sakin bir vurgu rengi
  static const Color primary = Color(0xFF2563EB); // calm blue
  static const Color primarySoft = Color(0xFFEFF4FF);

  // Yüzeyler
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF7F8FA);

  // Çizgi / kenarlık
  static const Color border = Color(0xFFE8EAED);
  static const Color divider = Color(0xFFF0F1F3);

  // Metin
  static const Color textPrimary = Color(0xFF1A1D21);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary = Color(0xFF9CA3AF);

  // Durum renkleri (yumuşak)
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFEAF7EE);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFDF3E7);
}
