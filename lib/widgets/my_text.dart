import 'package:flutter/material.dart';

class MyText extends StatelessWidget {
  final String text;
  final FontWeight fontWeight;
  final double fontsize;
  const MyText({
    super.key,
    required this.text,
    this.fontWeight = FontWeight.w500,
    this.fontsize = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: fontsize,
        fontWeight: fontWeight,
        color: Colors.black,
        // Color(0xff1b263b),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
