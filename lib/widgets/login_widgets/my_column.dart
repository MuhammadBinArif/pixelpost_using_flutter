import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/my_bottom_sheet_handle.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyColumn extends StatefulWidget {
  const MyColumn({super.key});

  @override
  State<MyColumn> createState() => _MyColumnState();
}

class _MyColumnState extends State<MyColumn> {
  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    final TextEditingController emailController = TextEditingController();
    final TextEditingController passwordController = TextEditingController();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 👇 Custom drag handle (you control the color!)
        MyBottomSheetHandle(),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey.shade400, // ✅ Set your desired color here
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 16),
        // Your actual content
        MyText(
          text: "Welcome Back!",
          fontsize: 24,
          fontWeight: FontWeight.bold,
        ),
        SizedBox(height: height * 0.02),
        MyFormField(
          controller: emailController,
          labelText: "Email",
          suffixIcon: Icon(Icons.email),
          hintText: "Enter your email",
        ),
        SizedBox(height: height * 0.02),
        MyFormField(
          controller: passwordController,
          labelText: "Password",
          suffixIcon: Icon(Icons.lock),
          hintText: "Enter your password",
          obscureText: true,
        ),
        SizedBox(height: height * 0.03),
      ],
    );
  }
}
