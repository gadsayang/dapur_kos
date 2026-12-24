import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'services/firebase_service.dart';
import 'state/auth_provider.dart';
import 'state/recipe_provider.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _initializedUid;

  void _syncUserSession(String? uid) {
    if (_initializedUid == uid) return;
    _initializedUid = uid;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RecipeProvider>().bindUser(uid);
      if (uid != null && Firebase.apps.isNotEmpty) {
        FirebaseService().initNotifications(uid: uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      final isLoggedIn = context.select<AuthProvider, bool>(
        (auth) => auth.isLoggedIn,
      );
      final uid = context.select<AuthProvider, String?>((auth) => auth.uid);
      _syncUserSession(isLoggedIn ? uid : null);
      return isLoggedIn ? const HomePage() : const LoginPage();
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        _syncUserSession(user?.uid);

        if (user != null) {
          return const HomePage();
        }
        return const LoginPage();
      },
    );
  }
}
