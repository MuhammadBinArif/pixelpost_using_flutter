import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

/// Responsive "Forgot Password?" row widget.
///
/// Adapts spacing and text size based on screen width:
/// - Mobile (< 600px): Compact spacing, smaller text
/// - Tablet (600-1024px): Medium spacing
/// - Desktop (> 1024px): Generous spacing
class MyRowForgotPassword extends StatelessWidget {
  const MyRowForgotPassword({super.key, required this.onResend});

  /// Callback when user taps "Forgot Password?"
  final Future<void> Function() onResend;

  @override
  Widget build(BuildContext context) {
    // Get screen dimensions using MediaQuery
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;

    // Determine device type based on width
    final bool isMobile = screenWidth < 600;
    final bool isTablet = screenWidth >= 600 && screenWidth < 1024;
    final bool isDesktop = screenWidth >= 1024;

    // Responsive spacing calculations
    final double leftSpacing = _calculateLeftSpacing(screenWidth);
    final double fontSize = _calculateFontSize(screenWidth);
    final EdgeInsets padding = _calculatePadding(screenWidth);

    return Padding(
      padding: padding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end, // Better than fixed spacing
        children: [
          // Flexible spacer instead of fixed SizedBox for responsiveness
          Expanded(
            flex: isDesktop ? 8 : (isTablet ? 6 : 4),
            child: const SizedBox.shrink(),
          ),

          // Clickable "Forgot Password?" text
          GestureDetector(
            onTap: onResend,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: MyText(
                text: "Forgot Password?",
                fontsize: fontSize,
                color: const Color.fromARGB(255, 100, 125, 255),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          // Right padding for balance
          SizedBox(width: screenWidth * 0.02),
        ],
      ),
    );
  }

  /// Calculates left spacing based on screen width
  double _calculateLeftSpacing(double width) {
    if (width < 360) {
      // Small phones
      return width * 0.45;
    } else if (width < 600) {
      // Mobile
      return width * 0.50;
    } else if (width < 768) {
      // Large phones/small tablets
      return width * 0.60;
    } else if (width < 1024) {
      // Tablets
      return width * 0.65;
    } else if (width < 1440) {
      // Small desktops
      return width * 0.70;
    } else {
      // Large desktops
      return width * 0.75;
    }
  }

  /// Calculates responsive font size
  double _calculateFontSize(double width) {
    if (width < 360) {
      return 12; // Small phones
    } else if (width < 600) {
      return 14; // Mobile
    } else if (width < 1024) {
      return 16; // Tablets
    } else {
      return 18; // Desktop
    }
  }

  /// Calculates responsive padding
  EdgeInsets _calculatePadding(double width) {
    if (width < 600) {
      // Mobile: minimal horizontal padding
      return const EdgeInsets.symmetric(horizontal: 16);
    } else if (width < 1024) {
      // Tablet: moderate padding
      return const EdgeInsets.symmetric(horizontal: 32);
    } else {
      // Desktop: generous padding with max width constraint
      return const EdgeInsets.symmetric(horizontal: 64);
    }
  }
}

/// Alternative implementation using LayoutBuilder for more precise control
class MyRowForgotPasswordV2 extends StatelessWidget {
  const MyRowForgotPasswordV2({super.key, required this.onResend});

  final Future<void> Function() onResend;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxWidth = constraints.maxWidth;

        // Responsive values based on available width
        final double fontSize = maxWidth < 400
            ? 12
            : (maxWidth < 800 ? 14 : 16);
        final double rightPadding = maxWidth * 0.04;

        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: maxWidth * 0.04),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: onResend,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: maxWidth * 0.02,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: MyText(
                  text: "Forgot Password?",
                  fontsize: fontSize,
                  color: const Color.fromARGB(255, 100, 125, 255),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(width: rightPadding),
            ],
          ),
        );
      },
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:pixelpost_using_flutter/widgets/my_text.dart';

// class MyRowForgotPassword extends StatelessWidget {
//   const MyRowForgotPassword({
//     super.key,
//     required Future<void> Function() onResend,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       children: [
//         SizedBox(width: MediaQuery.of(context).size.width * 0.53),
//         MyText(
//           text: "Forgot Password?",
//           fontsize: 16,
//           color: const Color.fromARGB(255, 100, 125, 255),
//         ),
//       ],
//     );
//   }
// }
