import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/page_view_page.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_image.dart';

import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_login_and_signup_buttons.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class LoginOrSignupPage extends StatelessWidget {
  const LoginOrSignupPage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;

    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 255, 255, 255),
        body: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // MyImage(),
              PageViewPage(),
              SizedBox(height: height * 0.08),
              MyText(
                text: "Read Articles",
                fontsize: 40,
                fontWeight: FontWeight.bold,
              ),
              SizedBox(height: height * 0.015),
              const Text(
                "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                  color: Colors.grey,
                ),
              ),
              SizedBox(height: height * 0.05),
              MyLoginAndSignupButtons(),
            ],
          ),
        ),
      ),
    );
  }
}
