import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_bottom_sheet_handle.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_image.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_login_and_signup_buttons.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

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
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 👇 Custom drag handle (you control the color!)
                  MyBottomSheetHandle(),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color:
                          Colors.grey.shade400, // ✅ Set your desired color here
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Your actual content
                  ListTile(title: Text('Option 1')),
                  ListTile(title: Text('Option 2')),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ...existing code...
}

/**
 *  BottomSheet(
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
 * 
 * 
 * 
 */
