import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/config/app_config.dart';
import '../models/user_model.dart';

/// Kimlik doğrulama servisi.
///
/// [AppConfig.useFirebase] true ise FirebaseAuth, değilse bellek-içi DEMO
/// kimlik doğrulama (SharedPreferences ile oturum kalıcılığı) kullanılır.
class AuthService {
  AuthService() {
    if (!AppConfig.useFirebase) {
      _restoreDemoSession();
    } else {
      fb.FirebaseAuth.instance.authStateChanges().listen((u) async {
        if (u != null) {
          if (u.displayName == null) {
            try {
              await u.reload();
              final updated = fb.FirebaseAuth.instance.currentUser;
              if (updated != null) {
                _current = _fromFirebase(updated);
                _controller.add(_current);
                return;
              }
            } catch (_) {}
          }
          _current = _fromFirebase(u);
          _controller.add(_current);
        } else {
          _current = null;
          _controller.add(null);
        }
      });
    }
  }

  static const _uuid = Uuid();
  final _controller = StreamController<AppUser?>.broadcast();

  AppUser? _current;
  AppUser? get currentUser => _current;

  /// Oturum durumu akışı (AuthGate dinler).
  Stream<AppUser?> get authState => _controller.stream;

  Future<void> _restoreDemoSession() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('demo_uid');
    if (id != null) {
      _current = AppUser(
        id: id,
        name: prefs.getString('demo_name') ?? 'Öğrenci',
        email: prefs.getString('demo_email') ?? '',
        createdAt: DateTime.now(),
      );
    }
    _controller.add(_current);
  }

  AppUser _fromFirebase(fb.User u) => AppUser(
        id: u.uid,
        name: u.displayName ?? 'Öğrenci',
        email: u.email ?? '',
        photoUrl: u.photoURL,
        createdAt: u.metadata.creationTime ?? DateTime.now(),
      );

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (AppConfig.useFirebase) {
      final cred = await fb.FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      await cred.user!.updateDisplayName(name);
      await cred.user!.reload();
      final updatedUser = fb.FirebaseAuth.instance.currentUser ?? cred.user!;
      final user = _fromFirebase(updatedUser).copyWith(name: name);
      _current = user;
      _controller.add(user);
      return user;
    }
    return _demoSignIn(name: name, email: email);
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    if (AppConfig.useFirebase) {
      final cred = await fb.FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);
      await cred.user!.reload();
      final updatedUser = fb.FirebaseAuth.instance.currentUser ?? cred.user!;
      final user = _fromFirebase(updatedUser);
      _current = user;
      _controller.add(user);
      return user;
    }
    final name = email.split('@').first;
    return _demoSignIn(name: name, email: email);
  }

  Future<AppUser> _demoSignIn({
    required String name,
    required String email,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final user = AppUser(
      id: _uuid.v4(),
      name: name.isEmpty ? 'Öğrenci' : name,
      email: email,
      createdAt: DateTime.now(),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('demo_uid', user.id);
    await prefs.setString('demo_name', user.name);
    await prefs.setString('demo_email', user.email);
    _current = user;
    _controller.add(user);
    return user;
  }

  Future<void> signOut() async {
    if (AppConfig.useFirebase) {
      await fb.FirebaseAuth.instance.signOut();
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('demo_uid');
      await prefs.remove('demo_name');
      await prefs.remove('demo_email');
    }
    _current = null;
    _controller.add(null);
  }
}
