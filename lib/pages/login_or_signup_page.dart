import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_image.dart';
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
        body: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MyImage(),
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
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(10),
                      // border: Border.all(),
                    ),
                    width: width * 0.4,
                    height: height * 0.07,

                    child: Center(
                      child: MyText(text: "Sign Up", color: Colors.white),
                    ),
                  ),
                  // ElevatedButton(onPressed: () {}, child: const Text("Login")),
                  // SizedBox(width: width * 0.05),
                  // ElevatedButton(onPressed: () {}, child: const Text("Signup")),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
