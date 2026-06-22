/// Uygulama genel yapılandırması.
///
/// [geminiApiKey]: Gemini API anahtarınızı buraya ya da --dart-define ile verin.
///   flutter run --dart-define=GEMINI_API_KEY=xxxx
///
/// [useFirebase]: true yapıldığında gerçek Firebase (Auth/Firestore/Storage)
///   kullanılır. firebase_options.dart üretildikten (flutterfire configure)
///   sonra true yapın. false iken uygulama bellek-içi DEMO modunda çalışır;
///   böylece Firebase kurulumu olmadan da tüm ekranlar denenebilir.
class AppConfig {
  AppConfig._();

  /// Gemini API anahtarı. Güvenlik için production'da bu anahtarı istemciye
  /// gömmek yerine Cloud Functions üzerinden çağırmanız önerilir.
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'YOUR_GEMINI_API_KEY',
  );

  /// Kullanılacak Gemini modeli.
  static const String geminiModel = 'gemini-2.5-flash';

  /// Firebase'i gerçekten kullan. false => demo (bellek-içi) mod.
  static const bool useFirebase = true;

  static bool get hasGeminiKey => geminiApiKey.isNotEmpty;

  static const String appName = 'Notıq';
}
