import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/author/write_article_page.dart';
import 'package:pixelpost_using_flutter/pages/profile_page.dart';
import 'package:pixelpost_using_flutter/widgets/home/home_row.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_image.dart';
import 'package:pixelpost_using_flutter/widgets/my_popular_article.dart';
import 'package:pixelpost_using_flutter/widgets/my_posts_detail_page.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(left: 15, top: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MyText(
                  text: "Find your\nFavourite articles",
                  fontsize: 30,
                  fontWeight: FontWeight.w600,
                ),
                MyText(
                  text:
                      "Find articles that are very interseting\nfor your life",
                  fontsize: 16,
                  fontWeight: FontWeight.w400,
                  color: Colors.grey,
                ),
                SizedBox(height: height * 0.02),
                MyImage(),
                SizedBox(height: height * 0.01),
                MyText(text: "The secret to job interview\nsuccess"),
                MyText(
                  text: "By Josepth gard",
                  fontsize: 14,
                  fontWeight: FontWeight.w300,
                  color: Colors.grey,
                ),
                SizedBox(height: height * 0.02),
                const HomeRow(),
                SizedBox(height: height * 0.03),
                // Using ListView.builder for popular articles
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 7, // Number of articles you want to display
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: height * 0.03),
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (context) => const MyPostsDetailPage(),
                          ),
                        ),
                        child: MyPopularArticle(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const WriteArticlePage()),
            );
          },
          child: const Icon(
            Icons.add,
            color: Color.fromARGB(255, 100, 125, 255),
          ),
        ),
      ),
    );
  }
}
