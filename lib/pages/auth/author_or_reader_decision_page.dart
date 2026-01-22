import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_column_login.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class AuthorOrReaderDecisionPage extends StatelessWidget {
  const AuthorOrReaderDecisionPage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    return MyButton(
      width: width * 0.4,
      height: height * 0.07,
      color: Colors.grey,
      child: Center(
        child: MyText(text: "Login", color: Colors.white),
      ),
      onTap: () {
        showModalBottomSheet(
          context: context,

          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (context) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 12,
              ),
              child: Column(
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
                        MaterialPageRoute(
                          builder: (context) => const MyColumnLogin(),
                        ),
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
              ),
              // MyColumnLogin(),
            );
          },
        );
      },
    );
  }
}
