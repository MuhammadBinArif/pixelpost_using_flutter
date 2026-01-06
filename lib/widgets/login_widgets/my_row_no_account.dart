import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyRowNoAccount extends StatelessWidget {
  const MyRowNoAccount({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: MediaQuery.of(context).size.width * 0.1),
        MyText(
          text: "Don't have an account? ",
          color: Colors.grey,
          fontsize: 15,
        ),
        MyText(
          text: "Sign Up",
          color: const Color.fromARGB(255, 100, 125, 255),
          fontsize: 18,
        ),
      ],
    );
  }
}
