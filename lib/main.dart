import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'package:pixelpost_using_flutter/firebase_options.dart';
import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart';
import 'package:pixelpost_using_flutter/providers/auth_provider.dart';
import 'package:pixelpost_using_flutter/services/auth/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthenticationService>(create: (_) => AuthenticationService()),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) =>
              AuthProvider(context.read<AuthenticationService>())
                ..initialize(), // ✅ Now works because initialize() exists
        ),
      ],
      child: MaterialApp(
        title: 'PixelPost',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true),
        home: const AuthGate(),
      ),
    );
  }
}
