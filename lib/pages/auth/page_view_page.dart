import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/auth/page1.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class PageViewPage extends StatefulWidget {
  const PageViewPage({super.key});

  @override
  State<PageViewPage> createState() => _PageViewPageState();
}

class _PageViewPageState extends State<PageViewPage> {
  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;

    final PageController pageController = PageController(initialPage: 0);
    @override
    void dispose() {
      pageController.dispose();
      super.dispose();
    }

    return Column(
      children: [
        SizedBox(
          height: height * 0.48,
          width: width,
          child: PageView.builder(
            // allowImplicitScrolling: true,
            itemBuilder: (context, index) => Page1(),
            itemCount: 4,
            controller: pageController,
          ),
        ),
        Row(
          children: [
            SizedBox(width: width * 0.02),
            SmoothPageIndicator(
              effect: ExpandingDotsEffect(
                dotHeight: 10,
                dotWidth: 10,
                activeDotColor: const Color.fromARGB(255, 100, 125, 255),
                //  Colors.blue,
                dotColor: const Color.fromARGB(255, 196, 196, 196),
                spacing: 5,
                paintStyle: PaintingStyle.fill,
              ),
              controller: pageController,
              count: 4,
            ),
          ],
        ),
      ],
    );
  }
}
