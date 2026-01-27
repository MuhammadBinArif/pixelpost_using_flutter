import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/auth/login_button.dart';
import 'package:pixelpost_using_flutter/pages/auth/signup_button.dart';

class MyLoginAndSignupButtons extends StatelessWidget {
  const MyLoginAndSignupButtons({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;

    return Row(
      children: [
        SignupButton(),
        SizedBox(width: width * 0.08),
        LoginButton(),
      ],
    );
  }
}
