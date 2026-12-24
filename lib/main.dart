import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth_gate.dart';
import 'firebase_options.dart';
import 'services/firebase_service.dart';
import 'state/auth_provider.dart';
import 'state/recipe_provider.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase init warning: $e');
  }
  runApp(const DapurKosApp());
}

class DapurKosApp extends StatelessWidget {
  final Widget? homeOverride;
  final RecipeProvider? recipeProviderOverride;

  const DapurKosApp({
    super.key,
    this.homeOverride,
    this.recipeProviderOverride,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        if (recipeProviderOverride != null)
          ChangeNotifierProvider<RecipeProvider>.value(
            value: recipeProviderOverride!,
          )
        else
          ChangeNotifierProvider(create: (_) => RecipeProvider()..initialize()),
      ],
      child: Selector<RecipeProvider, ThemeMode>(
        selector: (_, provider) => provider.themeMode,
        builder: (context, themeMode, _) {
          return MaterialApp(
            title: 'DapurKos',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            home: homeOverride ?? const AuthGate(),
          );
        },
      ),
    );
  }
}
