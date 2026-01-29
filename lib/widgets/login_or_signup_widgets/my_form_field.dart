import 'package:flutter/material.dart';

class MyFormField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final Widget? suffixIcon;
  final String? hintText;
  final bool obscureText;
  final int? maxLines;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final void Function(String)? onFieldSubmitted; // ADD THIS LINE

  const MyFormField({
    super.key,
    required this.controller,
    required this.labelText,
    this.suffixIcon,
    this.hintText,
    this.obscureText = false,
    this.validator,
    this.maxLines,
    this.textInputAction,
    this.onFieldSubmitted, // ADD THIS LINE
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      validator: validator,
      controller: controller,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted, // ADD THIS LINE
      maxLines: obscureText ? 1 : maxLines,
      decoration: InputDecoration(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        labelText: labelText,
        hintText: hintText,
        suffixIcon: suffixIcon,
      ),
    );
  }
}

// import 'package:flutter/material.dart';

// class MyFormField extends StatelessWidget {
//   final TextEditingController controller;
//   final String labelText;
//   final Widget? suffixIcon;
//   final String? hintText;
//   final bool obscureText;
//   final int? maxLines;
//   final TextInputAction? textInputAction;
//   final String? Function(String?)? validator;
//   const MyFormField({
//     super.key,
//     required this.controller,
//     required this.labelText,
//     this.suffixIcon,
//     this.hintText,
//     this.obscureText = false,
//     this.validator,
//     this.maxLines,
//     this.textInputAction,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return TextFormField(
//       validator: validator,
//       controller: controller,
//       obscureText: obscureText,
//       textInputAction: textInputAction,
//       maxLines: obscureText ? 1 : maxLines,
//       decoration: InputDecoration(
//         border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//         labelText: labelText,
//         hintText: hintText,
//         suffixIcon: suffixIcon,
//       ),
//     );
//   }
// }
