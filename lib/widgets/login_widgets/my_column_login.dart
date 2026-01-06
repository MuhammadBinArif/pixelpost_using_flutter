import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_forgot_password.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_row_no_account.dart';
import 'package:pixelpost_using_flutter/widgets/my_bottom_sheet_handle.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyColumnLogin extends StatefulWidget {
  const MyColumnLogin({super.key});

  @override
  State<MyColumnLogin> createState() => _MyColumnLoginState();
}

class _MyColumnLoginState extends State<MyColumnLogin> {
  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    final TextEditingController emailController = TextEditingController();
    final TextEditingController passwordController = TextEditingController();

    @override
    void dispose() {
      emailController.dispose();
      passwordController.dispose();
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
            suffixIcon: Icon(Icons.email),
            hintText: "Enter your email",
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
            suffixIcon: Icon(Icons.lock),
            hintText: "Enter your password",
            obscureText: true,
          ),
          SizedBox(height: height * 0.03),
          MyRowForgotPassword(),
          SizedBox(height: height * 0.055),
          MyButton(
            width: width * 0.9,
            height: height * 0.07,
            onTap: () {},
            child: Center(
              child: MyText(text: "Login", fontsize: 25, color: Colors.white),
            ),
          ),
          SizedBox(height: height * 0.08),
          MyRowNoAccount(),
          SizedBox(height: height * 0.08),
        ],
      ),
    );
  }
}
