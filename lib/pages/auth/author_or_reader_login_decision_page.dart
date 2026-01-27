import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_widgets/my_column_login.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

/// Decision page for user to choose between Author and Reader login
/// Note: Login logic is universal. This page is for visual branding only.
class AuthorOrReaderLoginDecisionPage extends StatelessWidget {
  const AuthorOrReaderLoginDecisionPage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var height = size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        // Modern Gradient Background
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8F9FA), // Very light grey
              Color(0xFFFFFFFF), // White
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 20.0,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Logo with Shadow
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color.fromARGB(
                            255,
                            100,
                            125,
                            255,
                          ).withOpacity(0.15),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      size: 60,
                      color: Color.fromARGB(255, 100, 125, 255),
                    ),
                  ),
                  SizedBox(height: height * 0.04),

                  // Welcome Title
                  const MyText(
                    text: "Welcome Back",
                    fontsize: 32,
                    fontWeight: FontWeight.w800,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: height * 0.01),

                  // Subtitle
                  const MyText(
                    text: "Choose your account type to login",
                    fontsize: 16,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: height * 0.08),

                  // AUTHOR CARD
                  _buildRoleCard(
                    context: context,
                    icon: Icons.edit_rounded,
                    title: "As Author",
                    subtitle: "Login to manage your\narticles and stats",
                    color: const Color.fromARGB(255, 100, 125, 255),
                    // Both call same Universal Login
                    onTap: () => _showLoginBottomSheet(context),
                  ),

                  const SizedBox(height: 20),

                  // READER CARD
                  _buildRoleCard(
                    context: context,
                    icon: Icons.menu_book_rounded,
                    title: "As Reader",
                    subtitle: "Login to continue\nreading your favorites",
                    color: Colors.grey.shade800,
                    // Both call same Universal Login
                    onTap: () => _showLoginBottomSheet(context),
                  ),

                  SizedBox(height: height * 0.05),

                  // Back Button
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const MyText(
                      text: "Go Back",
                      fontsize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper Widget to build beautiful cards
  Widget _buildRoleCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        // Added InkWell for Ripple Effect (Tap Feedback)
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        splashColor: color.withOpacity(0.1),
        highlightColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          // Horizontal Layout for better space usage
          child: Row(
            children: [
              // Icon Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 28, color: color),
              ),
              const SizedBox(width: 20),
              // Text Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MyText(
                      text: title,
                      fontsize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                    const SizedBox(height: 6),
                    MyText(
                      text: subtitle,
                      fontsize: 14,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              // Arrow Icon
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: color.withOpacity(0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Show login form as bottom sheet
  void _showLoginBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom,
              top: 12,
            ),
            // Calls Universal Login Widget
            child: const MyColumnLogin(),
          ),
        );
      },
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
// import 'package:pixelpost_using_flutter/widgets/login_widgets/my_column_login.dart';
// import 'package:pixelpost_using_flutter/widgets/my_text.dart';

// class AuthorOrReaderDecisionPage extends StatelessWidget {
//   const AuthorOrReaderDecisionPage({super.key});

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
//               child: Column(
//                 children: [
//                   SizedBox(height: height * 0.2),
//                   MyText(
//                     text:
//                         "Do you want to read articles\n                    or\n          write articles?",
//                     fontsize: 20,
//                     fontWeight: FontWeight.w600,
//                   ),
//                   SizedBox(height: height * 0.05),
//                   MyButton(
//                     width: width * 0.5,
//                     height: height * 0.05,
//                     child: Center(child: MyText(text: "Login as Author")),
//                     onTap: () {
//                       Navigator.of(context).pop(
//                         MaterialPageRoute(
//                           builder: (context) => const MyColumnLogin(),
//                         ),
//                       );
//                     },
//                   ),
//                   SizedBox(height: height * 0.03),
//                   MyButton(
//                     width: width * 0.5,
//                     height: height * 0.05,
//                     child: Center(child: MyText(text: "Login as Reader")),
//                     onTap: () {},
//                   ),
//                 ],
//               ),
//               // MyColumnLogin(),
//             );
//           },
//         );
//       },
//     );
//   }
// }
