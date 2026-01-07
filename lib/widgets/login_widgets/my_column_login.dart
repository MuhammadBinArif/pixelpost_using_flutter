import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart'; // Adjust path
import 'package:pixelpost_using_flutter/pages/main_page.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_forgot_password.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_no_account.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_bottom_sheet_handle.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyColumnLogin extends StatefulWidget {
  const MyColumnLogin({super.key});

  @override
  State<MyColumnLogin> createState() => _MyColumnLoginState();
}

class _MyColumnLoginState extends State<MyColumnLogin> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final AuthenticationService _authService =
      AuthenticationService(); // 👈 Use service
  bool _isLoading = false;

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final email = emailController.text.trim();
    final password = passwordController.text;

    setState(() => _isLoading = true);

    try {
      // Sign in with Firebase
      await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Check email verification status
      final isVerified = _authService.isEmailVerified;

      if (!mounted) return;

      if (isVerified) {
        // ✅ Verified user → proceed to app
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainPage()),
        );
      } else {
        // ❌ Unverified user → show verification screen
        _showUnverifiedUserDialog(email);
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      _showError(e.message);
    } catch (e) {
      if (!mounted) return;
      _showError('An unexpected error occurred. Please check your connection.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showUnverifiedUserDialog(String email) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Email Not Verified'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Your email address is not verified.'),
            const SizedBox(height: 10),
            Text('We sent a verification link to:\n$email'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              await _resendVerificationEmail();
            },
            child: const Text('Resend Verification'),
          ),
        ],
      ),
    );
  }

  Future<void> _resendVerificationEmail() async {
    setState(() => _isLoading = true);
    try {
      await _authService.sendEmailVerification();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification email resent!'),
          backgroundColor: Colors.green,
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      _showError(e.message);
    } catch (e) {
      if (!mounted) return;
      _showError('Failed to resend verification email.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MyBottomSheetHandle(),
            SizedBox(height: height * 0.02),
            const SizedBox(height: 16),

            MyText(
              text: "Welcome Back!",
              fontsize: 28,
              fontWeight: FontWeight.bold,
            ),
            SizedBox(height: height * 0.05),

            MyText(
              text: "Email Address",
              color: Colors.grey,
              fontsize: 15,
              fontWeight: FontWeight.w500,
            ),
            SizedBox(height: height * 0.01),

            MyFormField(
              controller: emailController,
              labelText: "Email",
              suffixIcon: const Icon(Icons.email),
              hintText: "Enter your email",
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email is required';
                }
                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value.trim())) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
            SizedBox(height: height * 0.035),

            MyText(
              text: "Password",
              color: Colors.grey,
              fontsize: 15,
              fontWeight: FontWeight.w500,
            ),
            SizedBox(height: height * 0.01),

            MyFormField(
              controller: passwordController,
              labelText: "Password",
              suffixIcon: const Icon(Icons.lock),
              hintText: "Enter your password",
              obscureText: true,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Password is required';
                }
                if (value.length < 6) {
                  return 'Password must be at least 6 characters';
                }
                return null;
              },
            ),
            SizedBox(height: height * 0.03),
            MyRowForgotPassword(),
            SizedBox(height: height * 0.055),

            MyButton(
              width: width * 0.9,
              height: height * 0.07,
              onTap: _isLoading ? null : _login,
              child: Center(
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : MyText(text: "Login", fontsize: 25, color: Colors.white),
              ),
            ),
            SizedBox(height: height * 0.08),
            MyRowNoAccount(),
            SizedBox(height: height * 0.08),
          ],
        ),
      ),
    );
  }
}

// import 'package:flutter/material.dart';

// import 'package:pixelpost_using_flutter/pages/main_page.dart';
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
// import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_forgot_password.dart';
// import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_no_account.dart';
// import 'package:pixelpost_using_flutter/widgets/my_bottom_sheet_handle.dart';
// import 'package:pixelpost_using_flutter/widgets/my_text.dart';

// class MyColumnLogin extends StatefulWidget {
//   const MyColumnLogin({super.key});

//   @override
//   State<MyColumnLogin> createState() => _MyColumnLoginState();
// }

// class _MyColumnLoginState extends State<MyColumnLogin> {
//   // ✅ Declare ALL state OUTSIDE build()
//   final TextEditingController emailController = TextEditingController();
//   final TextEditingController passwordController = TextEditingController();
//   final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

//   @override
//   void dispose() {
//     emailController.dispose();
//     passwordController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final size = MediaQuery.of(context).size;
//     final width = size.width;
//     final height = size.height;

//     return SingleChildScrollView(
//       child: Form(
//         key: _formKey, // 🔑 Attach Form key
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             MyBottomSheetHandle(),
//             SizedBox(height: height * 0.02),
//             const SizedBox(height: 16),

//             MyText(
//               text: "Welcome Back!",
//               fontsize: 28,
//               fontWeight: FontWeight.bold,
//             ),
//             SizedBox(height: height * 0.05),

//             MyText(
//               text: "Email Address",
//               color: Colors.grey,
//               fontsize: 15,
//               fontWeight: FontWeight.w500,
//             ),
//             SizedBox(height: height * 0.01),

//             // ✅ Email field with validator
//             MyFormField(
//               controller: emailController,
//               labelText: "Email",
//               suffixIcon: const Icon(Icons.email),
//               hintText: "Enter your email",
//               validator: (value) {
//                 if (value == null || value.trim().isEmpty) {
//                   return 'Email is required';
//                 }
//                 final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
//                 if (!emailRegex.hasMatch(value.trim())) {
//                   return 'Please enter a valid email';
//                 }
//                 return null;
//               },
//             ),
//             SizedBox(height: height * 0.035),

//             MyText(
//               text: "Password",
//               color: Colors.grey,
//               fontsize: 15,
//               fontWeight: FontWeight.w500,
//             ),
//             SizedBox(height: height * 0.01),

//             // ✅ Password field with validator
//             MyFormField(
//               controller: passwordController,
//               labelText: "Password",
//               suffixIcon: const Icon(Icons.lock),
//               hintText: "Enter your password",
//               obscureText: true,
//               validator: (value) {
//                 if (value == null || value.isEmpty) {
//                   return 'Password is required';
//                 }
//                 if (value.length < 6) {
//                   return 'Password must be at least 6 characters';
//                 }
//                 return null;
//               },
//             ),
//             SizedBox(height: height * 0.03),
//             MyRowForgotPassword(),
//             SizedBox(height: height * 0.055),

//             // ✅ Login Button
//             MyButton(
//               width: width * 0.9,
//               height: height * 0.07,
//               onTap: () {
//                 // 🔍 Force validation
//                 if (_formKey.currentState!.validate()) {
//                   FocusScope.of(context).unfocus(); // hide keyboard

//                   // ✅ Show success or navigate
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(content: Text('✅ Logging in...')),
//                   );

//                   // Example navigation
//                   Navigator.pushReplacement(
//                     context,
//                     MaterialPageRoute(builder: (_) => const MainPage()),
//                   );
//                 }
//                 // ❌ If invalid, TextFormField automatically shows error
//               },
//               child: Center(
//                 child: MyText(text: "Login", fontsize: 25, color: Colors.white),
//               ),
//             ),
//             SizedBox(height: height * 0.08),
//             MyRowNoAccount(),
//             SizedBox(height: height * 0.08),
//           ],
//         ),
//       ),
//     );
//   }
// }
