import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_column_login.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class LoginButton extends StatelessWidget {
  const LoginButton({super.key});

  @override
  Widget build(BuildContext context) {
    // 📏 Use `MediaQuery` safely inside `build`
    final size = MediaQuery.sizeOf(context); // ✅ Preferred in Flutter 3.19+
    final width = size.width;
    final height = size.height;

    return MyButton(
      width: width * 0.4,
      height: height * 0.07,
      color: Colors.grey,
      child: Center(
        child: MyText(text: "Login", color: Colors.white),
      ),
      onTap: () {
        print("🔴 [DEBUG] Login Button Tapped");

        // ❗ No need for try-catch here — showModalBottomSheet rarely throws
        // unless `context` is invalid (which it isn't here).
        // Instead, ensure `context` is still valid before using it.
        if (!context.mounted) return; // ✅ Guard against unmounted context

        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (BuildContext sheetContext) {
            print("🔴 [DEBUG] Building Bottom Sheet...");
            final sheetSize = MediaQuery.sizeOf(sheetContext);
            return Container(
              height: sheetSize.height * 0.9,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  left: 24,
                  right: 24,
                  bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
                  top: 12,
                ),
                child: const MyColumnLogin(),
              ),
            );
          },
        );
      },
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:pixelpost_using_flutter/pages/auth/author_or_reader_decision_page.dart';
// import 'package:pixelpost_using_flutter/pages/login_author_or_reader_page.dart';

// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
// import 'package:pixelpost_using_flutter/widgets/login_widgets/my_column_login.dart';

// import 'package:pixelpost_using_flutter/widgets/my_text.dart';

// class LoginPage extends StatelessWidget {
//   const LoginPage({super.key});

//   @override
//   Widget build(BuildContext context) {
//     var size = MediaQuery.of(context).size;
//     var width = size.width;
//     var height = size.height;
//     return MyButton(
//       width: width * 0.4,
//       height: height * 0.07,
//       color: Colors.grey,
//       child: Center(
//         child: MyText(text: "Login", color: Colors.white),
//       ),
//       onTap: () {
//         Navigator.of(context).pushReplacement(
//           MaterialPageRoute(builder: (context) => AuthorOrReaderDecisionPage()),
//         );
//         showModalBottomSheet(
//           context: context,

//           isScrollControlled: true,
//           shape: const RoundedRectangleBorder(
//             borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//           ),
//           builder: (context) {
//             return Padding(
//               padding: EdgeInsets.only(
//                 left: 16,
//                 right: 16,
//                 bottom: MediaQuery.of(context).viewInsets.bottom,
//                 top: 12,
//               ),
//               child:
//                   // LoginAuthorOrReaderPage(),
//                   MyColumnLogin(),
//             );
//           },
//         );
//       },
//     );
//   }

//   // ...existing code...
// }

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
