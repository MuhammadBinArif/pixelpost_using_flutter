import 'package:flutter/material.dart';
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
                Chip(
                  label: Text('Technology'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                Chip(
                  label: Text('Science'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                Chip(
                  label: Text('Health'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                Chip(
                  label: Text('Business'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                Chip(
                  label: Text('Entertainment'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                Chip(
                  label: Text('Sports'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
