import 'package:flutter/material.dart';

class MyText extends StatelessWidget {
  final String text;
  final FontWeight fontWeight;
  final double fontsize;
  final Color? color;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  const MyText({
    super.key,
    required this.text,
    this.fontWeight = FontWeight.w500,
    this.fontsize = 20,
    this.color,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: textAlign,
      maxLines: maxLines,
      style: TextStyle(
        fontSize: fontsize,
        fontWeight: fontWeight,
        color: color ?? Colors.black,

        overflow: overflow,
      ),
    );
  }
}
