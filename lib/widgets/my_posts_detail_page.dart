import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_image.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyPostsDetailPage extends StatelessWidget {
  const MyPostsDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    return Scaffold(
      backgroundColor: const Color.fromARGB(230, 255, 255, 255),
      body: Padding(
        padding: const EdgeInsets.all(19.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: height * 0.03),
              Row(
                children: [
                  SizedBox(width: width * 0.05),
                  IconButton.filled(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.arrow_back_sharp),
                  ),
                ],
              ),
              SizedBox(height: height * 0.03),
              MyImage(),
              SizedBox(height: height * 0.03),
              MyText(text: "Doritos", color: Colors.grey),
              SizedBox(height: height * 0.03),
              MyText(text: "The snack that everyone is craving for"),
            ],
          ),
        ),
      ),
    );
  }
}
