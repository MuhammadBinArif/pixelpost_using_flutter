import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_image.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class MyPostsDetailPage extends StatelessWidget {
  final Article? article; // Make optional for backward compatibility

  const MyPostsDetailPage({super.key, this.article});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;

    // Use article data if provided, otherwise use hardcoded values
    final title = article?.title ?? "The snack that everyone is craving for";
    final author = article?.authorName ?? "Doritos";
    final imageUrl = article?.coverImage;
    final content = article?.content ?? "Default content...";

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
              // Use MyImage widget if it can accept a URL, or use Image.network
              imageUrl != null
                  ? Image.network(
                      imageUrl,
                      width: double.infinity,
                      height: height * 0.3,
                      fit: BoxFit.cover,
                    )
                  : const MyImage(), // Your existing widget
              SizedBox(height: height * 0.03),
              MyText(text: author, color: Colors.grey),
              SizedBox(height: height * 0.03),
              MyText(text: title),
              SizedBox(height: height * 0.03),
              // Add article content
              Text(content, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}
