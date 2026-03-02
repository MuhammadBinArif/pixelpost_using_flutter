import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/auth/email_verification_page.dart';
import 'package:pixelpost_using_flutter/pages/auth/login_or_signup_page.dart';
import 'package:pixelpost_using_flutter/pages/home_page.dart';
import 'package:pixelpost_using_flutter/pages/main_page.dart';

// 👇 NEW: Authentication gatekeeper
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // While waiting for auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        // If user is not logged in → show login
        if (user == null) {
          return const LoginOrSignupPage(); // 👈 Your login screen
        }

        // // If user is not logged in → show login
        // if (user == null) {
        //   return const LoginPage(); // 👈 Your login screen
        // }

        // If user is logged in but NOT verified → show verification screen
        if (!user.emailVerified) {
          return const EmailVerificationPage(); // 👈 Create this screen
        }

        // If user is logged in AND verified → show main app
        return const MainPage();
      },
    );
  }
}
