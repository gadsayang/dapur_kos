import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseService? _injectedFirebaseService;
  FirebaseService? _firebaseService;
  StreamSubscription<User?>? _authSub;

  bool _isLoggedIn = false;
  bool _isLoading = false;
  String? _uid;
  String _userName = 'Anak Kos';
  String _userEmail = 'anakkos@dapurkos.id';
  String? _errorMessage;

  AuthProvider({FirebaseService? firebaseService})
    : _injectedFirebaseService = firebaseService {
    _initAuthListener();
  }

  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String? get uid => _uid;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String? get errorMessage => _errorMessage;

  FirebaseService? get _service {
    if (_injectedFirebaseService != null) return _injectedFirebaseService;
    if (Firebase.apps.isEmpty) return null;
    return _firebaseService ??= FirebaseService();
  }

  void _initAuthListener() {
    final service = _service;
    if (service == null) return;

    _syncFromUser(service.currentUser, notify: false);
    _authSub = service.authStateChanges.listen((user) {
      _syncFromUser(user, notify: true);
    });
  }

  void _syncFromUser(User? user, {bool notify = true}) {
    if (user == null) {
      _isLoggedIn = false;
      _uid = null;
      _userName = 'Anak Kos';
      _userEmail = 'anakkos@dapurkos.id';
    } else {
      _isLoggedIn = true;
      _uid = user.uid;
      _userEmail = user.email ?? 'anakkos@dapurkos.id';
      final display = user.displayName?.trim() ?? '';
      _userName = display.isNotEmpty
          ? display
          : _userEmail.split('@').first;
    }
    if (notify) {
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    _errorMessage = null;

    final service = _service;
    if (service == null) {
      if (trimmedEmail.isNotEmpty) {
        _userEmail = trimmedEmail;
        _userName = trimmedEmail.split('@').first;
      }
      _uid = 'local_user';
      _isLoggedIn = true;
      notifyListeners();
      return true;
    }

    _isLoading = true;
    notifyListeners();
    try {
      final cred = await service.signInWithEmail(
        email: trimmedEmail,
        password: password,
      );
      _syncFromUser(cred.user, notify: false);
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Gagal masuk: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    _errorMessage = null;

    final service = _service;
    if (service == null) {
      _userName = trimmedName.isEmpty ? 'Anak Kos' : trimmedName;
      _userEmail = trimmedEmail.isEmpty ? 'anakkos@dapurkos.id' : trimmedEmail;
      _uid = 'local_user';
      _isLoggedIn = true;
      notifyListeners();
      return true;
    }

    _isLoading = true;
    notifyListeners();
    try {
      final cred = await service.registerWithEmail(
        name: trimmedName,
        email: trimmedEmail,
        password: password,
      );
      _syncFromUser(cred.user, notify: false);
      if (trimmedName.isNotEmpty) {
        _userName = trimmedName;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Gagal mendaftar: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    final service = _service;
    if (service != null) {
      await service.signOut();
    }
    _isLoggedIn = false;
    _uid = null;
    _errorMessage = null;
    notifyListeners();
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi tidak sesuai.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
      default:
        return 'Autentikasi gagal ($code).';
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
