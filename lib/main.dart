import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/login_or_signup_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home:
          // const PageViewPage(),
          const LoginOrSignupPage(),
      // MainPage(),
    );
  }
}
