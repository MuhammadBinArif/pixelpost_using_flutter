import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';
import 'package:pixelpost_using_flutter/widgets/signup_widgets/my_column_signup.dart';

class AuthorOrReaderSignupDecisionPage extends StatelessWidget {
  const AuthorOrReaderSignupDecisionPage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var height = size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      // Use a gradient background for a premium feel
      body: Container(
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
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // App Logo with subtle shadow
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
                        ).withValues(alpha: 0.15),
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
                  text: "Join PixelPost",
                  fontsize: 32,
                  fontWeight: FontWeight.w800,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: height * 0.01),

                // Subtitle
                const MyText(
                  text: "Tell us who you are to get started",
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
                  subtitle: "Create, publish, and engage\nwith your audience",
                  color: const Color.fromARGB(255, 100, 125, 255),
                  isAuthor: true,
                ),

                const SizedBox(height: 20),

                // READER CARD
                _buildRoleCard(
                  context: context,
                  icon: Icons.menu_book_rounded,
                  title: "As Reader",
                  subtitle:
                      "Discover stories, save articles,\nand follow creators",
                  color: Colors.grey.shade800,
                  isAuthor: false,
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
    );
  }

  Widget _buildRoleCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool isAuthor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showSignupBottomSheet(context, isAuthor: isAuthor),
        borderRadius: BorderRadius.circular(24),
        splashColor: color.withValues(alpha: 0.1),
        highlightColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withValues(alpha: 0.1)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              // Icon Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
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
                color: color.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSignupBottomSheet(BuildContext context, {required bool isAuthor}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent, // Allows for custom corners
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
            child: MyColumnSignup(isAuthor: isAuthor),
          ),
        );
      },
    );
  }
}
