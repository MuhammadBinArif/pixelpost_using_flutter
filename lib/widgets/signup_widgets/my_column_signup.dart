import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pixelpost_using_flutter/pages/auth/email_verification_page.dart';
import 'package:pixelpost_using_flutter/providers/auth_provider.dart';
import 'package:pixelpost_using_flutter/models/user.dart' as UserModels;
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

// Assuming MyButton is imported somewhere. If not, replace with ElevatedButton style.
// Using a standard ElevatedButton for design control here.
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';

class MyColumnSignup extends StatefulWidget {
  final bool isAuthor;

  const MyColumnSignup({super.key, required this.isAuthor});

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

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  // ... [Keep your existing _showError, _showSuccess, _signUp methods here] ...
  // I will paste the working _signUp logic below so you have the full file.

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _signUp() async {
    print("🔴 [DEBUG] Sign Up Button Pressed");

    // 1. Validate inputs
    if (!_formKey.currentState!.validate()) {
      print("🔴 [DEBUG] Validation Failed. Navigation aborted.");
      return;
    }

    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    final role = widget.isAuthor
        ? UserModels.UserRole.author
        : UserModels.UserRole.reader;

    setState(() => _isLoading = true);

    try {
      print("🔴 [DEBUG] Calling AuthProvider...");
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // 2. Attempt Registration
      final success = await authProvider.register(
        name: name,
        email: email,
        password: password,
        role: role,
      );

      if (success) {
        // SUCCESSFUL FLOW
        print("🔴 [DEBUG] Registration SUCCESS. Preparing navigation...");

        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Registration Successful! Please go back to verify your email.",
              ),
              backgroundColor: Colors.green,
            ),
          );
          // Close the bottom sheet
        }

        // Wait for sheet to slide down
        await Future.delayed(const Duration(milliseconds: 300));

        if (mounted) {
          print("🔴 [DEBUG] Navigating to Email Verification Page...");

          // Use rootNavigator to ensure we reach the top level
          Navigator.of(context, rootNavigator: true).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const EmailVerificationPage(),
            ),
          );
        }
      } else {
        // FAILED FLOW
        print(
          "🔴 [DEBUG] Registration FAILED. Reason: ${authProvider.errorMessage}",
        );

        if (authProvider.errorMessage != null) {
          _showError(authProvider.errorMessage!);
        }

        // IMPORTANT: If it fails, we stop loading but keep the screen open
        // so the user can correct their mistake.
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("🔴 [DEBUG] CRASH: $e");
      _showError("An unexpected error occurred.");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final primaryColor = const Color.fromARGB(255, 100, 125, 255);

    return SingleChildScrollView(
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

            // Role Indicator (Pill Shape)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: widget.isAuthor
                    ? primaryColor.withValues(alpha: 0.1)
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.isAuthor ? Icons.edit : Icons.menu_book,
                    size: 16,
                    color: widget.isAuthor
                        ? primaryColor
                        : Colors.grey.shade700,
                  ),
                  const SizedBox(width: 8),
                  MyText(
                    text: widget.isAuthor ? "Author Signup" : "Reader Signup",
                    fontsize: 14,
                    fontWeight: FontWeight.w600,
                    color: widget.isAuthor
                        ? primaryColor
                        : Colors.grey.shade800,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Title
            const Align(
              alignment: Alignment.centerLeft,
              child: MyText(
                text: "Create Account",
                fontsize: 32,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: MyText(
                text: "Enter your details to get started",
                fontsize: 14,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 32),

            // Inputs
            _buildInput(
              controller: nameController,
              hint: "Full Name",
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 20),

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
              onTap: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
            const SizedBox(height: 20),

            _buildPasswordInput(
              controller: confirmPasswordController,
              hint: "Confirm Password",
              obscure: _obscureConfirm,
              onTap: () => setState(() => _obscureConfirm = !_obscureConfirm),
            ),

            const SizedBox(height: 40),

            // Gradient Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _signUp,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: primaryColor, // Fallback
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  // Using a gradient container approach requires different styling,
                  // keeping it solid primaryColor with shadow for simplicity and performance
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
                        "Sign Up",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            SizedBox(height: height * 0.05),
          ],
        ),
      ),
    );
  }

  // ... (Keep the rest of the class the same) ...

  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isEmail = false,
  }) {
    return MyFormField(
      controller: controller,
      labelText:
          hint, // FIXED: Changed hintText to labelText (Required parameter)
      hintText: hint, // Added this too so the hint appears in the field
      suffixIcon: Icon(icon, color: Colors.grey),
      validator: (value) {
        if (value == null || value.isEmpty) return '$hint is required';
        if (isEmail && !RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
          return 'Please enter a valid email';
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
      labelText:
          hint, // FIXED: Changed hintText to labelText (Required parameter)
      hintText: hint, // Added this too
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
