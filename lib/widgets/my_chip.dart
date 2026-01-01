import 'package:flutter/material.dart';

class MyChip extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  const MyChip({
    super.key,
    required this.label,
    this.backgroundColor = const Color.fromARGB(255, 228, 225, 225),
  });

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      labelStyle: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
      backgroundColor: backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }
}
