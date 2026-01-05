import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_image.dart';

class Page1 extends StatelessWidget {
  const Page1({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(padding: EdgeInsets.all(40), child: MyImage()),
    );
  }
}
