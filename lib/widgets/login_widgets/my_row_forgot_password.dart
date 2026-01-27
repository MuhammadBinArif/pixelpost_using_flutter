import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyRowForgotPassword extends StatelessWidget {
  const MyRowForgotPassword({
    super.key,
    required Future<void> Function() onResend,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: MediaQuery.of(context).size.width * 0.53),
        MyText(
          text: "Forgot Password?",
          fontsize: 16,
          color: const Color.fromARGB(255, 100, 125, 255),
        ),
      ],
    );
  }
}
