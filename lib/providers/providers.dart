import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/community_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/data_repository.dart';
import '../services/gemini_service.dart';

/// Servis sağlayıcıları (uygulama boyunca tekil).
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final geminiServiceProvider = Provider<GeminiService>((ref) => GeminiService());

final dataRepositoryProvider =
    Provider<DataRepository>((ref) => DataRepository());

/// Oturum durumu akışı.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authServiceProvider).authState;
});

/// Mevcut kullanıcı (oturum yoksa null).
final currentUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authStateProvider).valueOrNull;
});

/// Belge listesi akışı.
final documentsProvider = StreamProvider((ref) {
  return ref.watch(dataRepositoryProvider).documents;
});

/// Quiz sonuçları akışı.
final resultsProvider = StreamProvider((ref) {
  return ref.watch(dataRepositoryProvider).results;
});

/// Topluluk gönderileri akışı.
final postsProvider = StreamProvider((ref) {
  return ref.watch(dataRepositoryProvider).posts;
});

/// Belirli bir kişiyle olan sohbet akışı.
final chatProvider =
    StreamProvider.family<List<ChatMessage>, String>((ref, peerId) {
  return ref.watch(dataRepositoryProvider).chatStream(peerId);
});

/// Bir gönderinin yorum akışı.
final commentsProvider =
    StreamProvider.family<List<PostComment>, String>((ref, postId) {
  return ref.watch(dataRepositoryProvider).commentsStream(postId);
});
