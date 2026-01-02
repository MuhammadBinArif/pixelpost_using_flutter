import 'package:flutter/material.dart';

class MyImage extends StatelessWidget {
  const MyImage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    return ClipRRect(
      borderRadius: BorderRadiusGeometry.circular(30),
      child: Image.asset(
        'assets/images/focus.jpeg',
        fit: BoxFit.cover,
        width: width * 0.9,
        height: height * 0.4,
      ),
    );
  }
}
