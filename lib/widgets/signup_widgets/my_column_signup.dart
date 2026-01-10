import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/main_page.dart';
import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart'; // Adjust path
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_bottom_sheet_handle.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyColumnSignup extends StatefulWidget {
  const MyColumnSignup({super.key});

  @override
  State<MyColumnSignup> createState() => _MyColumnSignupState();
}

class _MyColumnSignupState extends State<MyColumnSignup> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final AuthenticationService _authService = AuthenticationService();

  bool _isLoading = false;
  bool _isVerificationSent = false; // Tracks if verification email was sent
  bool _isEmailVerified = false; // Tracks current verification status

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;

    final email = emailController.text.trim();
    final password = passwordController.text;

    setState(() => _isLoading = true);

    try {
      // 1. Create user account
      await _authService.signUpWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 2. Send verification email
      await _authService.sendEmailVerification();

      // 3. Update UI state
      setState(() {
        _isVerificationSent = true;
        _isEmailVerified = false;
        _isLoading = false;
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification email sent! Please check your inbox.'),
          backgroundColor: Colors.green,
        ),
      );
    } on AuthException catch (e) {
      setState(() => _isLoading = false);
      _showError(e.message);
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('An unexpected error occurred. Please try again.');
    }
  }

  Future<void> _checkEmailVerification() async {
    setState(() => _isLoading = true);
    try {
      // Reload user to get latest verification status
      await _authService.reloadUser();
      final isVerified = _authService.isEmailVerified;
      setState(() {
        _isEmailVerified = isVerified;
        _isLoading = false;
      });

      if (isVerified) {
        // Navigate to main app
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const MainPage()),
        ); // Adjust route
      } else {
        _showError('Email not verified yet. Please check your inbox.');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Failed to check verification status.');
    }
  }

  Future<void> _resendVerificationEmail() async {
    setState(() => _isLoading = true);
    try {
      await _authService.sendEmailVerification();
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification email resent!'),
          backgroundColor: Colors.green,
        ),
      );
    } on AuthException catch (e) {
      setState(() => _isLoading = false);
      _showError(e.message);
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Failed to resend verification email.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;

    // Show verification screen after signup
    if (_isVerificationSent && !_isEmailVerified) {
      return _buildVerificationScreen(
        width: width,
        height: height,
        onCheckVerification: _checkEmailVerification,
        onResendEmail: _resendVerificationEmail,
        isLoading: _isLoading,
      );
    }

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
              text: "Create Account!",
              fontsize: 28,
              fontWeight: FontWeight.bold,
            ),
            SizedBox(height: height * 0.05),

            // 🔹 Name
            MyText(
              text: "Full Name",
              color: Colors.grey,
              fontsize: 15,
              fontWeight: FontWeight.w500,
            ),
            SizedBox(height: height * 0.01),
            MyFormField(
              controller: nameController,
              labelText: "Name",
              suffixIcon: const Icon(Icons.person),
              hintText: "Enter your name",
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Name is required';
                }
                if (value.trim().length < 2) {
                  return 'Name must be at least 2 characters';
                }
                return null;
              },
            ),
            SizedBox(height: height * 0.03),

            // 🔹 Email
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
                final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
                if (!emailRegex.hasMatch(value.trim())) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
            SizedBox(height: height * 0.03),

            // 🔹 Password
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

            // 🔹 Confirm Password
            MyText(
              text: "Re-Enter Password",
              color: Colors.grey,
              fontsize: 15,
              fontWeight: FontWeight.w500,
            ),
            SizedBox(height: height * 0.01),
            MyFormField(
              controller: confirmPasswordController,
              labelText: "Re-Password",
              suffixIcon: const Icon(Icons.lock),
              hintText: "Re-enter your password",
              obscureText: true,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please confirm your password';
                }
                if (value != passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
            SizedBox(height: height * 0.03),

            SizedBox(height: height * 0.055),

            MyButton(
              width: width * 0.9,
              height: height * 0.07,
              onTap: _isLoading ? null : _signUp,
              child: Center(
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : MyText(
                        text: "Sign Up",
                        fontsize: 25,
                        color: Colors.white,
                      ),
              ),
            ),
            SizedBox(height: height * 0.08),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationScreen({
    required double width,
    required double height,
    required VoidCallback onCheckVerification,
    required VoidCallback onResendEmail,
    required bool isLoading,
  }) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MyBottomSheetHandle(),
          SizedBox(height: height * 0.02),
          const SizedBox(height: 16),

          MyText(
            text: "Verify Your Email",
            fontsize: 28,
            fontWeight: FontWeight.bold,
          ),
          SizedBox(height: height * 0.05),

          const Text(
            "We've sent a verification link to:\n",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.5),
          ),
          Text(
            emailController.text.trim(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
          SizedBox(height: height * 0.08),

          // Check Verification Button
          MyButton(
            width: width * 0.9,
            height: height * 0.07,
            onTap: isLoading ? null : onCheckVerification,
            child: Center(
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : MyText(
                      text: "Check Verification",
                      fontsize: 20,
                      color: Colors.white,
                    ),
            ),
          ),
          SizedBox(height: height * 0.04),

          // Resend Email Button
          MyButton(
            width: width * 0.9,
            height: height * 0.07,
            onTap: isLoading ? null : onResendEmail,
            child: Center(
              child: MyText(
                text: "Resend Verification Email",
                fontsize: 20,
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(height: height * 0.04),

          // Sign Out Button
          TextButton(
            onPressed: () async {
              await _authService.signOut();
              Navigator.pop(context); // Go back to signup form
            },
            child: const Text(
              "Sign Out & Start Over",
              style: TextStyle(color: Colors.red, fontSize: 16),
            ),
          ),
          SizedBox(height: height * 0.08),
        ],
      ),
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
// import 'package:pixelpost_using_flutter/widgets/my_bottom_sheet_handle.dart';
// import 'package:pixelpost_using_flutter/widgets/my_text.dart';

// class MyColumnSignup extends StatefulWidget {
//   const MyColumnSignup({super.key});

//   @override
//   State<MyColumnSignup> createState() => _MyColumnSignupState();
// }

// class _MyColumnSignupState extends State<MyColumnSignup> {
//   // ✅ Move ALL state OUTSIDE build()
//   final TextEditingController nameController = TextEditingController();
//   final TextEditingController emailController = TextEditingController();
//   final TextEditingController passwordController = TextEditingController();
//   final TextEditingController confirmPasswordController =
//       TextEditingController(); // 🔑 separate controller!
//   final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

//   @override
//   void dispose() {
//     nameController.dispose();
//     emailController.dispose();
//     passwordController.dispose();
//     confirmPasswordController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final size = MediaQuery.of(context).size;
//     final width = size.width;
//     final height = size.height;

//     return SingleChildScrollView(
//       child: Form(
//         key: _formKey, // 🔑 wrap in Form
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             MyBottomSheetHandle(),
//             SizedBox(height: height * 0.02),
//             const SizedBox(height: 16),

//             MyText(
//               text: "Create Account!",
//               fontsize: 28,
//               fontWeight: FontWeight.bold,
//             ),
//             SizedBox(height: height * 0.05),

//             // 🔹 Name
//             MyText(
//               text: "Full Name",
//               color: Colors.grey,
//               fontsize: 15,
//               fontWeight: FontWeight.w500,
//             ),
//             SizedBox(height: height * 0.01),
//             MyFormField(
//               controller: nameController,
//               labelText: "Name",
//               suffixIcon: const Icon(Icons.person),
//               hintText: "Enter your name",
//               validator: (value) {
//                 if (value == null || value.trim().isEmpty) {
//                   return 'Name is required';
//                 }
//                 if (value.trim().length < 2) {
//                   return 'Name must be at least 2 characters';
//                 }
//                 return null;
//               },
//             ),
//             SizedBox(height: height * 0.03),

//             // 🔹 Email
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
//                 final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
//                 if (!emailRegex.hasMatch(value.trim())) {
//                   return 'Please enter a valid email';
//                 }
//                 return null;
//               },
//             ),
//             SizedBox(height: height * 0.03),

//             // 🔹 Password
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

//             // 🔹 Confirm Password
//             MyText(
//               text: "Re-Enter Password",
//               color: Colors.grey,
//               fontsize: 15,
//               fontWeight: FontWeight.w500,
//             ),
//             SizedBox(height: height * 0.01),
//             MyFormField(
//               controller: confirmPasswordController,
//               labelText: "Re-Password",
//               suffixIcon: const Icon(Icons.lock),
//               hintText: "Re-enter your password",
//               obscureText: true,
//               validator: (value) {
//                 if (value == null || value.isEmpty) {
//                   return 'Please confirm your password';
//                 }
//                 if (value != passwordController.text) {
//                   return 'Passwords do not match';
//                 }
//                 return null;
//               },
//             ),
//             SizedBox(height: height * 0.03),

//             SizedBox(height: height * 0.055),

//             // 🔹 Sign Up Button
//             MyButton(
//               width: width * 0.9,
//               height: height * 0.07,
//               onTap: () {
//                 if (_formKey.currentState!.validate()) {
//                   FocusScope.of(context).unfocus();

//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(content: Text('✅ Account created!')),
//                   );

//                   // TODO: Call signup API or navigate
//                 }
//               },
//               child: Center(
//                 child: MyText(
//                   text: "Sign Up",
//                   fontsize: 25,
//                   color: Colors.white,
//                 ),
//               ),
//             ),
//             SizedBox(height: height * 0.08),
//           ],
//         ),
//       ),
//     );
//   }
// }
