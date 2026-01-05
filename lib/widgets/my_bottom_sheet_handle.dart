import 'package:flutter/material.dart';

class MyBottomSheetHandle extends StatelessWidget {
  final Color color;
  const MyBottomSheetHandle({super.key, this.color = Colors.grey});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
