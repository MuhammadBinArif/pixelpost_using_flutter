import 'package:flutter/material.dart';

class MyMoodboardImage extends StatelessWidget {
  const MyMoodboardImage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Image.asset(
            'assets/images/focus.jpeg',
            width: width * 0.45,
            height: height * 0.25,
            fit: BoxFit.cover,
          ),
        ),
        SizedBox(width: width * 0.07),
        Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.asset(
                'assets/images/thinking.jpg',
                width: width * 0.35,
                height: height * 0.11,
                fit: BoxFit.cover,
              ),
            ),
            SizedBox(height: height * 0.02),
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.asset(
                'assets/images/cov.jpeg',
                width: width * 0.35,
                height: height * 0.11,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
