import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/firebase_service.dart';
import 'services/auth_provider.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await FirebaseService.initialize();

  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const AppleNetApp(),
    ),
  );
}

class AppleNetApp extends StatelessWidget {
  const AppleNetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Apple Net',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // Global RTL support for Arabic
      locale: const Locale('ar'),
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      home: const SplashScreen(),
    );
  }
}
