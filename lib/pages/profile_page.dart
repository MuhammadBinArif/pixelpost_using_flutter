import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/auth/login_or_signup_page.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    return SafeArea(
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: height * 0.7),
              MyButton(
                width: width * 0.8,
                height: height * 0.07,
                onTap: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (context) => const LoginOrSignupPage(),
                  ),
                ),
                child: Center(child: MyText(text: "Navigate to Signup Page")),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
