import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyPopularArticle extends StatelessWidget {
  const MyPopularArticle({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadiusGeometry.circular(10),
          child: Image.asset(
            "assets/images/doritos.png",
            fit: BoxFit.cover,

            width: width * 0.23,
            height: height * 0.13,
          ),
        ),
        SizedBox(width: width * 0.03),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MyText(
              text: "The snack that everyone\nis craving for",
              fontsize: 20,
              fontWeight: FontWeight.bold,
            ),
            SizedBox(height: height * 0.01),
            MyText(text: "By Doros", fontsize: 16, fontWeight: FontWeight.w500),
          ],
        ),
      ],
    );
  }
}
