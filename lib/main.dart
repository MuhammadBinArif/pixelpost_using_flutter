import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart'; // 1. Import Provider

// Import your options
import 'package:pixelpost_using_flutter/firebase_options.dart';

// Import your Services and Providers
import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart';
import 'package:pixelpost_using_flutter/providers/auth_provider.dart';
import 'package:pixelpost_using_flutter/services/auth/auth_gate.dart';

void main() async {
  // Ensure bindings are initialized before Firebase
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 2. Instantiate the Services
    final authService = AuthenticationService();
    final authProvider = AuthProvider(authService);

    // 3. Initialize the Provider logic
    // This sets up the listener for login/logout events
    authProvider.listenToAuthState();

    // This checks if the user was already logged in when the app opened
    authProvider.checkAuthStatus();

    return ChangeNotifierProvider.value(
      // 4. Provide the AuthProvider to the whole app
      value: authProvider,
      child: MaterialApp(
        title: 'PixelPost',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          // ... your existing theme code ...
        ),
        // Now AuthGate can access the Provider
        home: const AuthGate(),
      ),
    );
  }
}
