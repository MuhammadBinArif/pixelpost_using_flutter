import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/auth/login_page.dart';
import 'package:pixelpost_using_flutter/pages/auth/signup_page.dart';

class MyLoginAndSignupButtons extends StatelessWidget {
  const MyLoginAndSignupButtons({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;

    return Row(
      children: [
        SignupPage(),
        SizedBox(width: width * 0.08),
        LoginPage(),
      ],
    );
  }
}
