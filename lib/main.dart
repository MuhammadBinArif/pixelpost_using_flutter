import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pixelpost_using_flutter/firebase_options.dart';
import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart';
import 'package:pixelpost_using_flutter/providers/auth_provider.dart';
import 'package:pixelpost_using_flutter/services/auth/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // ✅ FIX: Comment out or delete this line.
    // It is crashing the app because the query doesn't match your Security Rules.
    // await _verifyFirebaseConnection();
  } catch (e) {
    debugPrint('❌ Firebase initialization failed: $e');
    runApp(FirebaseErrorApp(error: e.toString()));
    return;
  }

  // Create services and providers BEFORE runApp
  final authService = AuthenticationService();
  final authProvider = AuthProvider(authService);

  // Await initialization to ensure auth state is loaded
  await authProvider.initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthenticationService>.value(value: authService),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ],
      child: const MyApp(),
    ),
  );
}

/// 🔧 TEMPORARY: Verify Firestore connection and article count
Future<void> _verifyFirebaseConnection() async {
  try {
    final testDoc = await FirebaseFirestore.instance
        .collection('articles')
        .limit(1)
        .get(const GetOptions(source: Source.server));

    debugPrint('╔══════════════════════════════════════╗');
    debugPrint('║     FIREBASE CONNECTION VERIFIED     ║');
    debugPrint('╠══════════════════════════════════════╣');
    debugPrint('║ Articles in collection: ${testDoc.docs.length}');

    if (testDoc.docs.isNotEmpty) {
      final data = testDoc.docs.first.data();
      debugPrint('║ Sample: ${data['title']}');
      debugPrint('║ Status: ${data['status']}');
      debugPrint(
        '║ uploadedTime: ${data['uploadedTime'] != null ? 'EXISTS' : 'MISSING'}',
      );
    } else {
      debugPrint('║ ⚠️  COLLECTION IS EMPTY!');
    }
    debugPrint('╚══════════════════════════════════════╝');
  } catch (e) {
    debugPrint('❌ Firestore verification failed: $e');
    rethrow;
  }
}

/// Error screen shown when Firebase fails to initialize
class FirebaseErrorApp extends StatelessWidget {
  final String error;
  const FirebaseErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Firebase Initialization Failed',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 16),
                const Card(
                  color: Colors.orange,
                  child: Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Text(
                      'Check:\n'
                      '1. google-services.json (Android)\n'
                      '2. GoogleService-Info.plist (iOS)\n'
                      '3. Firebase project configuration',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PixelPost',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: const AuthGate(),
    );
  }
}
