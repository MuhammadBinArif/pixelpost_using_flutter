// main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:pixelpost_using_flutter/firebase_options.dart';

// Your login screen
import 'package:pixelpost_using_flutter/services/auth/auth_gate.dart'; // Your current screen

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PixelPost',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        // ... your theme
      ),
      home:
          // LoginOrSignupPage(),
          const AuthGate(), // 👈 This is your new root widget
    );
  }
}
