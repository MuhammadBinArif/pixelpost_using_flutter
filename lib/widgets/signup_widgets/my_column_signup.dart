import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/my_bottom_sheet_handle.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyColumnSignup extends StatefulWidget {
  const MyColumnSignup({super.key});

  @override
  State<MyColumnSignup> createState() => _MyColumnSignupState();
}

class _MyColumnSignupState extends State<MyColumnSignup> {
  // ✅ Move ALL state OUTSIDE build()
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController(); // 🔑 separate controller!
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;

    return SingleChildScrollView(
      child: Form(
        key: _formKey, // 🔑 wrap in Form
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

            // 🔹 Sign Up Button
            MyButton(
              width: width * 0.9,
              height: height * 0.07,
              onTap: () {
                if (_formKey.currentState!.validate()) {
                  FocusScope.of(context).unfocus();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('✅ Account created!')),
                  );

                  // TODO: Call signup API or navigate
                }
              },
              child: Center(
                child: MyText(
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
}
