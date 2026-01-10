import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_posts_detail_page.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyPopularArticle extends StatelessWidget {
  const MyPopularArticle({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Use fixed height for consistency (not screen percentage)
        final itemHeight = 100.0;

        return GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const MyPostsDetailPage(),
              ),
            );
          },
          child: Container(
            color: Colors.transparent, // 👈 Makes entire area tappable
            height: itemHeight,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(
                    10,
                  ), // Fixed: use direct constructor
                  child: Image.asset(
                    "assets/images/doritos.png",
                    fit: BoxFit.cover,
                    width: width * 0.23,
                    height: itemHeight,
                  ),
                ),
                SizedBox(width: 12), // Fixed spacing > percentage
                Expanded(
                  // Prevents overflow
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const MyText(
                        text: "The snack that everyone\nis craving for",
                        fontsize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      const SizedBox(height: 4),
                      const MyText(
                        text: "By Doros",
                        fontsize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:pixelpost_using_flutter/widgets/my_posts_detail_page.dart';
// import 'package:pixelpost_using_flutter/widgets/my_text.dart';

// class MyPopularArticle extends StatefulWidget {
//   const MyPopularArticle({super.key});

//   @override
//   State<MyPopularArticle> createState() => _MyPopularArticleState();
// }

// class _MyPopularArticleState extends State<MyPopularArticle> {
//   @override
//   Widget build(BuildContext context) {
//     var size = MediaQuery.of(context).size;
//     var width = size.width;
//     var height = size.height;
//     return GestureDetector(
//       onTap: () {
//         Navigator.of(context).pushReplacement(
//           MaterialPageRoute(builder: (context) => const MyPostsDetailPage()),
//         );
//       },
//       child: Row(
//         children: [
//           ClipRRect(
//             borderRadius: BorderRadiusGeometry.circular(10),
//             child: Image.asset(
//               "assets/images/doritos.png",
//               fit: BoxFit.cover,

//               width: width * 0.23,
//               height: height * 0.13,
//             ),
//           ),
//           SizedBox(width: width * 0.03),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const MyText(
//                 text: "The snack that everyone\nis craving for",
//                 fontsize: 20,
//                 fontWeight: FontWeight.bold,
//               ),
//               SizedBox(height: height * 0.01),
//               const MyText(
//                 text: "By Doros",
//                 fontsize: 16,
//                 fontWeight: FontWeight.w500,
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }
