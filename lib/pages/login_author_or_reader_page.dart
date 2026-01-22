import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_column_login.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class LoginAuthorOrReaderPage extends StatelessWidget {
  const LoginAuthorOrReaderPage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    return Column(
      children: [
        SizedBox(height: height * 0.2),
        MyText(
          text:
              "Do you want to read articles\n                    or\n          write articles?",
          fontsize: 20,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: height * 0.05),
        MyButton(
          width: width * 0.5,
          height: height * 0.05,
          child: Center(child: MyText(text: "Login as Author")),
          onTap: () {
            Navigator.of(context).pop(
              MaterialPageRoute(builder: (context) => const MyColumnLogin()),
            );
          },
        ),
        SizedBox(height: height * 0.03),
        MyButton(
          width: width * 0.5,
          height: height * 0.05,
          child: Center(child: MyText(text: "Login as Reader")),
          onTap: () {},
        ),
      ],
    );
  }
}
