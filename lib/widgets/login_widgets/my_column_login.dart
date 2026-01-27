import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pixelpost_using_flutter/providers/auth_provider.dart';
import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_forgot_password.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_no_account.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyColumnLogin extends StatefulWidget {
  const MyColumnLogin({super.key});

  @override
  State<MyColumnLogin> createState() => _MyColumnLoginState();
}

class _MyColumnLoginState extends State<MyColumnLogin> {
  // FIX 1: Direct initialization is safer than late final + initState
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // We use this specific instance for resend verification
  final AuthenticationService _authService = AuthenticationService();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    // Controllers are already initialized at declaration
  }

  void _showError(String message) {
    if (!mounted) return;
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
      // Use Provider to login
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.login(email, password);

      if (!mounted) return;

      if (success) {
        // Success: Close sheet and let AuthGate handle navigation
        if (mounted) Navigator.pop(context);
      } else {
        // Fail: Show error from provider
        final errorMsg = authProvider.errorMessage;
        if (errorMsg != null && errorMsg.isNotEmpty) {
          _showError(errorMsg);
        }
      }
    } catch (e) {
      if (mounted) _showError('An unexpected error occurred.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
    // FIX 2: Use MediaQuery.of for better compatibility
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final primaryColor = const Color.fromARGB(255, 100, 125, 255);

    return SingleChildScrollView(
      // Fix 3: Use Padding directly on ScrollView for keyboard handling
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 5,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

            // Role Indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.login, size: 16, color: primaryColor),
                  const SizedBox(width: 8),
                  MyText(
                    text: "Login",
                    fontsize: 14,
                    fontWeight: FontWeight.w600,
                    color: primaryColor,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Title
            const Align(
              alignment: Alignment.centerLeft,
              child: MyText(
                text: "Welcome Back",
                fontsize: 32,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: MyText(
                text: "Enter your credentials to continue",
                fontsize: 14,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 32),

            // Email Input
            _buildInput(
              controller: emailController,
              hint: "Email Address",
              icon: Icons.email_outlined,
              isEmail: true,
            ),
            const SizedBox(height: 20),

            // Password Input
            _buildPasswordInput(
              controller: passwordController,
              hint: "Password",
              obscure: _obscurePassword,
              onTap: () {
                if (mounted) {
                  setState(() => _obscurePassword = !_obscurePassword);
                }
              },
            ),

            const SizedBox(height: 20),

            // FIX 4: Removed onResend parameter
            MyRowForgotPassword(onResend: _resendVerificationEmail),

            const SizedBox(height: 40),

            // Login Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _login,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        "Login",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            SizedBox(height: height * 0.05),
            const MyRowNoAccount(),
            SizedBox(height: height * 0.08),
          ],
        ),
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isEmail = false,
  }) {
    return MyFormField(
      controller: controller,
      labelText: hint,
      hintText: hint,
      suffixIcon: Icon(icon, color: Colors.grey),
      validator: (value) {
        if (value == null || value.isEmpty) return '$hint is required';
        if (isEmail) {
          const pattern = r'^[^@]+@[^@]+\.[^@]+';
          if (!RegExp(pattern).hasMatch(value)) {
            return 'Please enter a valid email';
          }
        }
        return null;
      },
    );
  }

  Widget _buildPasswordInput({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onTap,
  }) {
    return MyFormField(
      controller: controller,
      labelText: hint,
      hintText: hint,
      obscureText: obscure,
      suffixIcon: IconButton(
        icon: Icon(
          obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          color: Colors.grey,
        ),
        onPressed: onTap,
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Password is required';
        if (value.length < 6) return 'Min 6 characters';
        return null;
      },
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart'; // Adjust path
// import 'package:pixelpost_using_flutter/pages/main_page.dart';
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
// import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_forgot_password.dart';
// import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_no_account.dart';
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_bottom_sheet_handle.dart';
// import 'package:pixelpost_using_flutter/widgets/my_text.dart';

// class MyColumnLogin extends StatefulWidget {
//   const MyColumnLogin({super.key});

//   @override
//   State<MyColumnLogin> createState() => _MyColumnLoginState();
// }

// class _MyColumnLoginState extends State<MyColumnLogin> {
//   final TextEditingController emailController = TextEditingController();
//   final TextEditingController passwordController = TextEditingController();
//   final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
//   final AuthenticationService _authService =
//       AuthenticationService(); // 👈 Use service
//   bool _isLoading = false;

//   void _showError(String message) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: Colors.red,
//         duration: const Duration(seconds: 3),
//       ),
//     );
//   }

//   Future<void> _login() async {
//     if (!_formKey.currentState!.validate()) return;

//     final email = emailController.text.trim();
//     final password = passwordController.text;

//     setState(() => _isLoading = true);

//     try {
//       // Sign in with Firebase
//       await _authService.signInWithEmailAndPassword(
//         email: email,
//         password: password,
//       );

//       // Check email verification status
//       final isVerified = _authService.isEmailVerified;

//       if (!mounted) return;

//       if (isVerified) {
//         // ✅ Verified user → proceed to app
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(builder: (_) => const MainPage()),
//         );
//       } else {
//         // ❌ Unverified user → show verification screen
//         _showUnverifiedUserDialog(email);
//       }
//     } on AuthException catch (e) {
//       if (!mounted) return;
//       _showError(e.message);
//     } catch (e) {
//       if (!mounted) return;
//       _showError('An unexpected error occurred. Please check your connection.');
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   void _showUnverifiedUserDialog(String email) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Email Not Verified'),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const Text('Your email address is not verified.'),
//             const SizedBox(height: 10),
//             Text('We sent a verification link to:\n$email'),
//           ],
//         ),
//         actions: [
//           TextButton(
//             onPressed: () {
//               Navigator.pop(context); // Close dialog
//             },
//             child: const Text('Cancel'),
//           ),
//           ElevatedButton(
//             onPressed: () async {
//               Navigator.pop(context); // Close dialog
//               await _resendVerificationEmail();
//             },
//             child: const Text('Resend Verification'),
//           ),
//         ],
//       ),
//     );
//   }

//   Future<void> _resendVerificationEmail() async {
//     setState(() => _isLoading = true);
//     try {
//       await _authService.sendEmailVerification();
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Verification email resent!'),
//           backgroundColor: Colors.green,
//         ),
//       );
//     } on AuthException catch (e) {
//       if (!mounted) return;
//       _showError(e.message);
//     } catch (e) {
//       if (!mounted) return;
//       _showError('Failed to resend verification email.');
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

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
//         key: _formKey,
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

//             MyFormField(
//               controller: emailController,
//               labelText: "Email",
//               suffixIcon: const Icon(Icons.email),
//               hintText: "Enter your email",
//               validator: (value) {
//                 if (value == null || value.trim().isEmpty) {
//                   return 'Email is required';
//                 }
//                 if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value.trim())) {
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

//             MyButton(
//               width: width * 0.9,
//               height: height * 0.07,
//               onTap: _isLoading ? null : _login,
//               child: Center(
//                 child: _isLoading
//                     ? const CircularProgressIndicator(color: Colors.white)
//                     : MyText(text: "Login", fontsize: 25, color: Colors.white),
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
