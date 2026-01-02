import 'package:flutter/material.dart';

class MyButton extends StatelessWidget {
  final double width;
  final double height;
  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  const MyButton({
    super.key,
    required this.width,
    required this.height,
    required this.child,
    required this.onTap,
    this.color = Colors.blue,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          // border: Border.all(),
        ),
        width: width,
        height: height,

        child: child,
      ),
    );
  }
}
