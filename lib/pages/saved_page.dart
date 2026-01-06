import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_moodboard_image.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class SavedPage extends StatelessWidget {
  const SavedPage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    return SafeArea(
      child: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsetsGeometry.only(left: 15, top: 60),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Saved Stories",
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: height * 0.01),
                Text(
                  "This is your best collection",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey,
                  ),
                ),
                SizedBox(height: height * 0.03),
                Row(
                  children: [
                    Text(
                      "All",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: width * 0.4),
                    Text(
                      "Moodboard",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: height * 0.02),
                MyMoodboardImage(),
                SizedBox(height: height * 0.03),
                Row(
                  children: [
                    MyText(text: "Architecture & Tech", fontsize: 18),
                    SizedBox(width: width * 0.25),
                    MyText(text: "12 Saved", fontsize: 14, color: Colors.grey),
                  ],
                ),
                SizedBox(height: height * 0.02),
                MyMoodboardImage(),
                SizedBox(height: height * 0.03),
                Row(
                  children: [
                    MyText(text: "Nature", fontsize: 18),
                    SizedBox(width: width * 0.3),
                    MyText(text: "8 Saved", fontsize: 14, color: Colors.grey),
                  ],
                ),
                SizedBox(height: height * 0.02),
                MyMoodboardImage(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
