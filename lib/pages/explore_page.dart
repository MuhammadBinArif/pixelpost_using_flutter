import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/widgets/explore_widgets/my_chip.dart';
import 'package:pixelpost_using_flutter/widgets/my_popular_article.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        //  Color(0xff778da9),
        // appBar: AppBar(title: const Text("Explore")),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(left: 15, top: 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MyText(
                  text: "Explores",
                  fontsize: 30,
                  fontWeight: FontWeight.bold,
                ),
                SizedBox(height: height * 0.015),
                MyText(
                  text: "Explore your favourite articles",
                  fontsize: 18,
                  fontWeight: FontWeight.w400,
                  color: Colors.grey,
                ),
                SizedBox(height: height * 0.03),
                SizedBox(
                  width: width * 0.9,
                  child: SearchBar(
                    backgroundColor: WidgetStateProperty.resolveWith((
                      Set<WidgetState> states,
                    ) {
                      if (states.contains(WidgetState.focused)) {
                        return Colors.grey[300];
                        // Color when focused
                      }
                      return Colors.grey[100]; // Default color
                    }),
                    leading: Padding(
                      padding: EdgeInsets.only(left: 30),
                      child: Icon(Icons.search, size: 28),
                    ),
                    hintText: "Search Topic",
                    hintStyle: WidgetStatePropertyAll(TextStyle(fontSize: 20)),
                  ),
                ),
                SizedBox(height: height * 0.02),
                Row(
                  children: [
                    MyChip(label: 'Technology'),
                    SizedBox(width: width * 0.03),
                    MyChip(label: 'Science'),
                    SizedBox(width: width * 0.03),
                    MyChip(label: 'Health'),
                  ],
                ),
                Row(
                  children: [
                    MyChip(label: 'Business'),
                    SizedBox(width: width * 0.03),
                    MyChip(label: 'Entertainment'),
                    SizedBox(width: width * 0.03),
                    MyChip(label: 'Sports'),
                  ],
                ),
                SizedBox(height: height * 0.02),
                Row(
                  children: [
                    const Text(
                      "Recommendation",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: width * 0.25),
                    const Text(
                      "See All",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Colors.grey,
                      ),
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
                SizedBox(height: height * 0.03),
                MyPopularArticle(),
                // It is best to use ListView.builder here
                // ListView.builder(itemBuilder: ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
