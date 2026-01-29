import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/auth/author_or_reader_signup_decision_page.dart';
import 'package:provider/provider.dart';
import 'package:pixelpost_using_flutter/providers/auth_provider.dart';
import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_forgot_password.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_no_account.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';
// ADD THESE IMPORTS
import 'package:pixelpost_using_flutter/pages/home_page.dart';

class MyColumnLogin extends StatefulWidget {
  const MyColumnLogin({super.key});

  @override
  State<MyColumnLogin> createState() => _MyColumnLoginState();
}

class _MyColumnLoginState extends State<MyColumnLogin> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final AuthenticationService _authService = AuthenticationService();

  bool _isLoading = false;
  bool _obscurePassword = true;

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
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.login(email, password);

      if (!mounted) return;

      if (success) {
        // NAVIGATE TO HOME PAGE INSTEAD OF JUST POPPING
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomePage()),
        );
      } else {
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
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final primaryColor = const Color.fromARGB(255, 100, 125, 255);

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 5,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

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

            _buildInput(
              controller: emailController,
              hint: "Email Address",
              icon: Icons.email_outlined,
              isEmail: true,
            ),
            const SizedBox(height: 20),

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

            MyRowForgotPassword(onResend: _resendVerificationEmail),

            const SizedBox(height: 40),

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
                          color: Color.fromARGB(255, 100, 125, 255),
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

            // OPTION 1: If MyRowNoAccount accepts onTap parameter
            // MyRowNoAccount(
            //   onSignUpTap: () {
            //     Navigator.push(
            //       context,
            //       MaterialPageRoute(
            //         builder: (context) => const AuthorOrReaderSignupDecisionPage(),
            //       ),
            //     );
            //   },
            // ),

            // OPTION 2: Replace MyRowNoAccount with inline implementation
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Don't have an account? ",
                  style: TextStyle(color: Colors.grey),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const AuthorOrReaderSignupDecisionPage(),
                      ),
                    );
                  },
                  child: Text(
                    "Sign Up",
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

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
