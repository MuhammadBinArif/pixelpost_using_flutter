import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/my_popular_article.dart';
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
        // Color(0xff778da9),
        // Color(0xff415a77),
        // appBar: AppBar(title: const Text("Home")),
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    width: width * 0.9,
                    height: height * 0.2,
                    child: Image.asset(
                      "assets/images/movement.jpeg",
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                SizedBox(height: height * 0.01),
                MyText(text: "The secret to job interview\nsuccess"),
                MyText(
                  text: "By Josepth gard",
                  fontsize: 14,
                  fontWeight: FontWeight.w300,
                  color: Colors.grey,
                ),
                SizedBox(height: height * 0.02),
                Row(
                  children: [
                    MyText(text: "Popular", fontsize: 22),
                    SizedBox(width: width * 0.55),
                    MyText(
                      text: "See All",
                      fontsize: 14,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey,
                    ),
                  ],
                ),
                SizedBox(height: height * 0.03),
                MyPopularArticle(),
                SizedBox(height: height * 0.03),
                MyPopularArticle(),
                SizedBox(height: height * 0.03),
                MyPopularArticle(),
                SizedBox(height: height * 0.03),
                MyPopularArticle(),
                SizedBox(height: height * 0.03),
                MyPopularArticle(),
                SizedBox(height: height * 0.03),
                MyPopularArticle(),
                SizedBox(height: height * 0.03),
                MyPopularArticle(),
                SizedBox(height: height * 0.03),
                MyPopularArticle(),
                // It is best to use ListView.builder here
                // ListView.builder(itemBuilder: ),
              ],
            ),
          ),
        ),
        // bottomNavigationBar: BottomNavigationBar(
        //   fixedColor: Colors.amber,
        //   currentIndex: 0,
        //   items: const <BottomNavigationBarItem>[
        //     BottomNavigationBarItem(
        //       icon: Icon(Icons.home, color: Colors.black),
        //       label: "Home",
        //     ),
        //     BottomNavigationBarItem(
        //       icon: Icon(Icons.explore, color: Colors.black),
        //       label: "Explore",
        //     ),
        //     BottomNavigationBarItem(
        //       icon: Icon(Icons.bookmark, color: Colors.black),
        //       label: "Saved",
        //     ),
        //     BottomNavigationBarItem(
        //       icon: Icon(Icons.person, color: Colors.black),
        //       label: "Profile",
        //     ),
        //   ],
        // ),
      ),
    );
  }
}
