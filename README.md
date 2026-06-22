# Notıq — Yapay Zeka Destekli Mobil Öğrenme Asistanı

## Öğrenci Bilgileri
- **Adı Soyadı:** Erenalp Türker
- **Öğrenci Numarası:** 24010509077

---

## Projenin Amacı ve Kısa Açıklaması
**Notıq**, öğrencilerin ders çalışma süreçlerini yapay zeka desteğiyle kolaylaştırmayı, verimli kılmayı ve bir sosyal öğrenme topluluğu oluşturmayı amaçlayan mobil bir öğrenme asistanıdır. 

Uzun ders notlarını, kitap sayfalarını veya PDF'leri anlamlı parçalara bölüp sindirmek öğrenciler için yorucu bir süreçtir. Notıq, bu probleme çözüm olarak geliştirilmiştir:
- Öğrencinin yüklediği PDF dosyalarını ve görselleri cihaz üzerinde işler ve Google'ın gelişmiş **Gemini 2.5 Flash** modeliyle analiz eder.
- Analiz sonucunda konuyu yapılandırılmış bir **Bilgi Haritasına** dönüştürür.
- İçerikten otomatik olarak **Sınav (Quiz)** soruları (Test, Boşluk Doldurma, Klasik) üretir. Klasik sorularda yapay zeka öğrencinin cevabını puanlayarak geri bildirim verir.
- Sınav sonuçlarına göre konu bazlı **Performans Raporu** ve zayıf konular için yapay zeka tarafından hazırlanan özel **Çalışma Tavsiyeleri** sunar.
- **Sesli Öğretmen** modülü sayesinde öğrenciye konuşarak soru sorma ve sesli cevap alma olanağı tanır.
- **Topluluk Akışı** ve **Anlık Birebir Sohbet (Chat)** özellikleri sayesinde öğrencilerin birbirleriyle gerçek zamanlı yardımlaşmasını sağlar.

---

## Kullanılan Teknolojiler / Kütüphaneler

Uygulamanın hem reaktif hem de bulut tabanlı kararlı çalışabilmesi için modern ve performansı yüksek teknolojiler tercih edilmiştir:

- **Flutter & Dart SDK (v3.9.2+):** Platformlar arası (Android ve iOS) uyumluluk ve hızlı arayüz geliştirme için kullanılmıştır.
- **Firebase Auth:** Güvenli kullanıcı kaydı, e-posta/şifre ile giriş adımları ve oturum takibi için entegre edilmiştir.
- **Cloud Firestore:** Kullanıcı verileri, ders belgeleri, bilgi haritaları, quiz sonuçları, topluluk gönderileri ve anlık mesajların gerçek zamanlı (real-time snapshots) olarak saklandığı NoSQL veri tabanı.
- **Google Generative AI SDK (`google_generative_ai`):** Google AI Studio üzerinden Gemini 2.5 Flash API entegrasyonu için kullanılmıştır. Metin analizleri, quiz üretimi ve sesli öğretmen yanıtları bu model tarafından üretilir.
- **Syncfusion Flutter PDF (`syncfusion_flutter_pdf`):** Cihaz üzerinde yerel olarak PDF metni ayıklamak için kullanılmıştır. Bu sayede seçilebilir PDF'ler doğrudan metin olarak Gemini'a gönderilir ve Gemini sunucularının taranmış/şifreli PDF'lerde çökmesi (multimodal veri işleme hatası) engellenmiş olur.
- **Riverpod (`flutter_riverpod`):** Uygulama genelinde reaktif state (durum) yönetimi, bağımlılıkların sağlanması (Dependency Injection) ve servis modüllerinin reaktif haberleşmesi için kullanılmıştır.
- **Go Router:** Sayfalar arası geçişler, derin bağlantılar ve kullanıcı oturum durumuna göre rota koruması (Auth Guard) için deklaratif yönlendirme kütüphanesi olarak kullanılmıştır.
- **Speech to Text (`speech_to_text`):** Kullanıcının mikrofona söylediği sözleri metne dönüştürmek için entegre edilmiştir. Google Ses Servisi eksikliği durumlarında oluşabilecek çökmeler `try-catch` bloklarıyla kontrol altına alınmıştır.
- **Flutter TTS (`flutter_tts`):** Yapay zekanın cevaplarını öğrenciye sesli olarak okumak için kullanılmıştır.
- **FL Chart:** Öğrencinin test performanslarını ve ders hakimiyetini grafiklerle görselleştirmek için kullanılmıştır.
- **SharedPreferences:** Çevrimdışı/Demo modunda çalışırken yerel cihaz oturum durumunu kaydetmek için entegre edilmiştir.

---

## Proje Klasör Yapısı

Uygulama, sürdürülebilir ve temiz kod prensipleri (Clean Architecture) doğrultusunda **Özellik Tabanlı (Feature-First)** bir klasör yapısına göre düzenlenmiştir:

```
lib/
├── app.dart                  # Uygulama ana widget ve rota tanımları
├── firebase_options.dart     # Firebase yapılandırma dosyası
├── main.dart                 # Uygulama giriş noktası (entrypoint)
├── core/                     # Çekirdek bileşenler, temalar ve yönlendirme
│   ├── config/               # Uygulama ayarları (API anahtarları, mod bayrakları)
│   ├── router/               # GoRouter rota yapılandırması ve yetkilendirme kontrolü
│   ├── theme/                # Renk paleti, yazı stilleri ve genel tema ayarları
│   └── widgets/              # Uygulama genelinde ortak kullanılan widget'lar
├── features/                 # Özellik modülleri (Ekranlar ve özelliğe özel widget'lar)
│   ├── auth/                 # Giriş, kayıt olma ekranları
│   ├── community/            # Topluluk akışı ve anlık mesajlaşma ekranı
│   ├── home/                 # Ana sayfa (Ders notları kütüphanesi)
│   ├── knowledge_map/        # Yapay zeka ile çıkarılan Bilgi Haritası görünümü
│   ├── library/              # Belgeler listesi ve detay ekranları
│   ├── performance/          # Grafiklerle ders bazlı performans ve eksik raporu
│   ├── profile/              # Profil ekranı
│   ├── quiz/                 # Yapay zeka tarafından üretilen Quiz ekranları (Test, Klasik, Boşluk Doldurma)
│   ├── upload/               # PDF ve fotoğraf yükleme, yerel metin çıkarma ekranı
│   └── voice/                # Sesli hoca / Yapay zeka sesli sohbet ekranı
├── models/                   # Veri modelleri (Firestore entegrasyonu için)
│   ├── community_model.dart  # Topluluk gönderileri ve mesajlaşma modelleri
│   ├── document_model.dart   # Yüklenen ders notları modelleri
│   ├── knowledge_map_model.dart # Bilgi haritası şemaları modelleri
│   ├── question_model.dart   # Quiz soruları modelleri
│   ├── quiz_result_model.dart # Sınav sonuçları modelleri
│   └── user_model.dart       # Kullanıcı profili modeli
├── providers/                # Riverpod durum yönetim (state provider) tanımları
│   └── providers.dart        # Global servis sağlayıcıları
└── services/                 # İş mantığı ve dış servis entegrasyonları
    ├── auth_service.dart     # Firebase Auth ve yerel demo oturum servisi
    ├── data_repository.dart  # Cloud Firestore veritabanı işlemlerini yürüten depo
    └── gemini_service.dart   # Google Gemini API entegrasyonu (Metin analizi, multimodal, quiz ve ses)
```

---

## Kurulum Adımları

Projeyi kendi yerel ortamınızda çalıştırabilmek için aşağıdaki adımları takip edin:

### 1. Ön Gereksinimler
- Cihazınızda **Flutter SDK (v3.9.2 veya üzeri)** kurulu olmalıdır.
- Cihazınızda **Java Development Kit (JDK)** ve **Android SDK** yüklü olmalıdır.

### 2. Depoyu Klonlama ve Bağımlılıkları Yükleme
Proje klasörünü yerel bilgisayarınıza indirin ve terminalde proje dizinine giderek bağımlılıkları indirin:
```bash
git clone https://github.com/erentrkr/Notiq.git
cd Notiq
flutter pub get
```

### 3. API ve Firebase Yapılandırması
1. **Gemini API Key:** `lib/core/config/app_config.dart` dosyasını açın ve `geminiApiKey` kısmına kendi Google AI Studio API anahtarınızı girin.
2. **Firebase Entegrasyonu:**
   - Firebase Console üzerinden yeni bir proje oluşturun.
   - Android ve iOS uygulamalarını Firebase projenize ekleyin.
   - `google-services.json` (Android için) ve `GoogleService-Info.plist` (iOS için) dosyalarını ilgili dizinlere yerleştirin veya FlutterFire CLI kullanarak `firebase_options.dart` dosyasını güncelleyin.
   - Firebase Console üzerinden **Authentication (Email/Password)** ve **Cloud Firestore** servislerini etkinleştirin.

---

## Çalıştırma / Kullanım Talimatları

### Hata Ayıklama (Debug) Modunda Çalıştırma
Bilgisayarınıza bir emulator veya gerçek cihaz bağlayarak projeyi şu komutla çalıştırabilirsiniz:
```bash
flutter run
```

### Release Modunda APK Derleme
Uygulamayı optimize edilmiş, imzalı bir APK olarak derlemek için aşağıdaki komutu çalıştırın:
```bash
flutter build apk --release
```
Derlenen APK dosyası `build/app/outputs/flutter-apk/app-release.apk` dizininde üretilecektir.

### Firebase Kuralları (Firestore Security Rules)
Topluluk ve sohbet mesajlarının canlı olarak çalışabilmesi için Firestore veritabanınızın kurallarını Firebase konsolunda şu şekilde ayarlamanız gerekir:
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

---

## Ekran Görüntüleri

Uygulamanın ana ekranlarından kesitler ve çalışma prensibini gösteren görseller aşağıda listelenmiştir:

| Giriş & Kayıt Ekranı | Kütüphane / Ana Sayfa |
|---|---|
| ![Giriş ve Kayıt](screenshots/Screenshot_1.png) | ![Kütüphane Akışı](screenshots/Screenshot_2.png) |

| Bilgi Haritası Modülü | Sınav (Quiz) / Sesli Öğretmen |
|---|---|
| ![Bilgi Haritası](screenshots/Screenshot_3.png) | ![Quiz ve Sesli Hoca](screenshots/Screenshot_4.png) |

---

## GitHub Proje Bağlantısı
Projenin kaynak kodlarına ve güncel sürümlerine aşağıdaki adresten ulaşabilirsiniz:
- [GitHub Repository](https://github.com/erentrkr/Notiq)

---

## Kaynakça veya Yararlanılan Bağlantılar
Uygulama geliştirilirken ve karşılaşılan hatalar çözümlenirken yararlanılan resmi kaynaklar şunlardır:
1. **Flutter Resmi Dokümantasyonu:** [https://docs.flutter.dev](https://docs.flutter.dev)
2. **Firebase Kurulum ve Entegrasyon Kılavuzları:** [https://firebase.google.com/docs](https://firebase.google.com/docs)
3. **Google Gemini Generative AI SDK Kılavuzu:** [https://ai.google.dev/gemini-api/docs](https://ai.google.dev/gemini-api/docs)
4. **Syncfusion Flutter PDF Kullanımı:** [https://pub.dev/packages/syncfusion_flutter_pdf](https://pub.dev/packages/syncfusion_flutter_pdf)
5. **Riverpod State Management Dokümantasyonu:** [https://riverpod.dev](https://riverpod.dev)
6. **Flutter TTS ve Speech To Text Paketleri:** [https://pub.dev/packages/flutter_tts](https://pub.dev/packages/flutter_tts) ve [https://pub.dev/packages/speech_to_text](https://pub.dev/packages/speech_to_text)
