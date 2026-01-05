import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/explore_page.dart';
import 'package:pixelpost_using_flutter/pages/home_page.dart';
import 'package:pixelpost_using_flutter/pages/profile_page.dart';
import 'package:pixelpost_using_flutter/pages/saved_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  _MainPageState createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;

  // List of your pages
  final List<Widget> _pages = [
    HomePage(), // Index 0
    ExplorePage(), // Index 1
    SavedPage(), // Index 2
    ProfilePage(), // Index 3
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(title: Text('My App')),
      body: _pages[_selectedIndex], // Show current page
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_border_outlined),
            label: 'Saved',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Color.fromARGB(255, 100, 125, 255),
        unselectedItemColor: Colors.grey[300],
        onTap: _onItemTapped,
      ),
    );
  }
}
