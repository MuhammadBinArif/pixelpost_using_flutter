import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_image.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_login_and_signup_buttons.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BottomSheet(
        onClosing: () {},
        builder: (context) {
          var size = MediaQuery.of(context).size;
          var width = size.width;
          var height = size.height;
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.05),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MyImage(),
                SizedBox(height: height * 0.15),
                MyText(text: "Read Articles", fontsize: 40),
                SizedBox(height: height * 0.02),
                MyText(
                  text: "Login to your account to continue reading articles",
                  fontsize: 16,
                  color: Colors.grey,
                ),
                SizedBox(height: height * 0.05),
                MyLoginAndSignupButtons(),
              ],
            ),
          );
        },
        enableDrag: true,
      ),
    );
  }
}
