import 'package:flutter/material.dart';

class AuthProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  String _userName = 'Anak Kos';
  String _userEmail = 'anakkos@dapurkos.id';

  bool get isLoggedIn => _isLoggedIn;
  String get userName => _userName;
  String get userEmail => _userEmail;

  void login({required String email, required String password}) {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isNotEmpty) {
      _userEmail = trimmedEmail;
      if (_userName == 'Anak Kos') {
        _userName = trimmedEmail.split('@').first;
      }
    }
    _isLoggedIn = true;
    notifyListeners();
  }

  void register({
    required String name,
    required String email,
    required String password,
  }) {
    _userName = name.trim().isEmpty ? 'Anak Kos' : name.trim();
    _userEmail = email.trim().isEmpty ? 'anakkos@dapurkos.id' : email.trim();
    _isLoggedIn = true;
    notifyListeners();
  }

  void logout() {
    _isLoggedIn = false;
    notifyListeners();
  }
}
