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
  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;

    final TextEditingController nameController = TextEditingController();
    final TextEditingController emailController = TextEditingController();
    final TextEditingController passwordController = TextEditingController();

    @override
    void dispose() {
      emailController.dispose();
      passwordController.dispose();
      nameController.dispose();
      super.dispose();
    }

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 👇 Custom drag handle (you control the color!)
          MyBottomSheetHandle(),
          SizedBox(height: height * 0.02),

          const SizedBox(height: 16),
          // Your actual content
          MyText(
            text: "Create Account!",
            fontsize: 28,
            fontWeight: FontWeight.bold,
          ),
          SizedBox(height: height * 0.05),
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
            suffixIcon: Icon(Icons.person),
            hintText: "Enter your name",
          ),
          SizedBox(height: height * 0.03),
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
            suffixIcon: Icon(Icons.email),
            hintText: "Enter your email",
          ),
          SizedBox(height: height * 0.03),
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
            suffixIcon: Icon(Icons.lock),
            hintText: "Enter your password",
            obscureText: true,
          ),
          SizedBox(height: height * 0.03),
          MyText(
            text: "Re-Enter Password",
            color: Colors.grey,
            fontsize: 15,
            fontWeight: FontWeight.w500,
          ),
          SizedBox(height: height * 0.01),
          MyFormField(
            controller: passwordController,
            labelText: "Re-Password",
            suffixIcon: Icon(Icons.lock),
            hintText: "Enter your password",
            obscureText: true,
          ),
          SizedBox(height: height * 0.03),

          SizedBox(height: height * 0.055),
          MyButton(
            width: width * 0.9,
            height: height * 0.07,
            onTap: () {},
            child: Center(
              child: MyText(text: "Sign Up", fontsize: 25, color: Colors.white),
            ),
          ),
          SizedBox(height: height * 0.08),
        ],
      ),
    );
  }
}
