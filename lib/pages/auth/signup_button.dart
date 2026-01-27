import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/auth/author_or_reader_signup_decision_page.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

// FIXED: Renamed class to reflect that it is a Button component
class SignupButton extends StatelessWidget {
  const SignupButton({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;

    return MyButton(
      width: width * 0.4,
      height: height * 0.07,
      color: const Color.fromARGB(255, 100, 125, 255),
      child: Center(
        child: MyText(text: "Sign Up", color: Colors.white),
      ),
      onTap: () {
        // Navigate to Author/Reader signup decision page
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const AuthorOrReaderSignupDecisionPage(),
          ),
        );
      },
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
// import 'package:pixelpost_using_flutter/widgets/my_text.dart';
// import 'package:pixelpost_using_flutter/widgets/signup_widgets/my_column_signup.dart';

// class SignupPage extends StatelessWidget {
//   const SignupPage({super.key});

//   @override
//   Widget build(BuildContext context) {
//     var size = MediaQuery.of(context).size;
//     var width = size.width;
//     var height = size.height;
//     return MyButton(
//       width: width * 0.4,
//       height: height * 0.07,
//       color: const Color.fromARGB(255, 100, 125, 255),
//       child: Center(
//         child: MyText(text: "Sign Up", color: Colors.white),
//       ),
//       onTap: () {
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
//               child: MyColumnSignup(),
//             );
//           },
//         );
//       },
//     );
//   }
// }
