import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class HomeRow extends StatelessWidget {
  const HomeRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        MyText(text: "Popular", fontsize: 22),
        SizedBox(width: MediaQuery.of(context).size.width * 0.55),
        MyText(
          text: "See All",
          fontsize: 14,
          fontWeight: FontWeight.w400,
          color: Colors.grey,
        ),
      ],
    );
  }
}
