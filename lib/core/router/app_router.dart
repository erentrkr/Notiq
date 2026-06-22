import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/community/chat_screen.dart';
import '../../features/community/community_screen.dart';
import '../../features/home/dashboard_screen.dart';
import '../../features/home/home_shell.dart';
import '../../features/knowledge_map/knowledge_map_screen.dart';
import '../../features/library/library_screen.dart';
import '../../features/performance/performance_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/quiz/quiz_screen.dart';
import '../../features/upload/upload_screen.dart';
import '../../features/voice/voice_teacher_screen.dart';
import '../../providers/providers.dart';

/// Uygulama yönlendirici sağlayıcısı. Oturum durumuna göre login/uygulama
/// arasında yönlendirme yapar.
final routerProvider = Provider<GoRouter>((ref) {
  final authService = ref.watch(authServiceProvider);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: _GoRouterRefresh(authService.authState),
    redirect: (context, state) {
      final loggedIn = authService.currentUser != null;
      final atAuth = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (!loggedIn && !atAuth) return '/login';
      if (loggedIn && atAuth) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),

      // Alt menülü ana kabuk
      ShellRoute(
        builder: (_, __, child) => HomeShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const DashboardScreen()),
          GoRoute(path: '/library', builder: (_, __) => const LibraryScreen()),
          GoRoute(
            path: '/community',
            builder: (_, __) => const CommunityScreen(),
          ),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),

      // Tam ekran (push) rotaları
      GoRoute(path: '/upload', builder: (_, __) => const UploadScreen()),
      GoRoute(
        path: '/document/:id',
        builder: (_, s) =>
            KnowledgeMapScreen(documentId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/quiz/:id',
        builder: (_, s) => QuizScreen(documentId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/performance',
        builder: (_, __) => const PerformanceScreen(),
      ),
      GoRoute(path: '/voice', builder: (_, __) => const VoiceTeacherScreen()),
      GoRoute(
        path: '/chat/:peerId',
        builder: (_, s) => ChatScreen(
          peerId: s.pathParameters['peerId']!,
          peerName: s.uri.queryParameters['name'] ?? 'Sohbet',
        ),
      ),
    ],
  );
});

/// Bir Stream'i Listenable'a çeviren yardımcı (go_router refresh için).
class _GoRouterRefresh extends ChangeNotifier {
  _GoRouterRefresh(Stream<dynamic> stream) {
    notifyListeners();
    _sub = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
