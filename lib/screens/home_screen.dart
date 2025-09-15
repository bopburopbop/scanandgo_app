import 'package:flutter/material.dart';
import 'package:salomon_bottom_bar/salomon_bottom_bar.dart';
import 'record_screen.dart';
import 'scan_qr_screen.dart';
import 'account_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 1;
  final PageController _pageController = PageController(initialPage: 1);

  final List<Widget> _screens = [
    RecordScreen(),
    ScanQRScreen(),
    AccountScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      _pageController.animateToPage(
        index,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Column(
            children: [
              SizedBox(height: screenHeight * 0.12),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: NeverScrollableScrollPhysics(),
                  children: _screens,
                ),
              ),
            ],
          ),

          Container(
            padding: EdgeInsets.only(
              left: screenWidth * 0.06,
              right: screenWidth * 0.1,
              top: screenHeight * 0.065,
              bottom: screenHeight * 0.03,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color.fromRGBO(65, 167, 73, 1),
                  Color.fromRGBO(13, 104, 42, 1),
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(22),
                bottomRight: Radius.circular(22),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 8,
                  spreadRadius: 2,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Image.asset(
                  'assets/app-logo.png',
                  height: 40,
                ),
                const SizedBox(width: 15),
                const Text(
                  'SCAN & GO',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Eurostile',
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      // Float NavBar
      extendBody: true, 
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(bottom: screenHeight * 0.04), 
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.05), 
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color.fromRGBO(58, 156, 66, 1),
                Color.fromRGBO(13, 104, 42, 1),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(30), 
            boxShadow: [
              BoxShadow(
                color: const Color.fromARGB(137, 0, 0, 0),
                offset: Offset(0, 12),
                blurRadius: 10,
                spreadRadius: -10,
              )
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10), 
            child: SalomonBottomBar(
              currentIndex: _selectedIndex,
              onTap: _onItemTapped,
              selectedItemColor: const Color.fromARGB(0, 13, 104, 42),
              selectedColorOpacity: 0, 
              unselectedItemColor: Colors.white70,
              itemPadding: EdgeInsets.symmetric(horizontal: 0, vertical: 5),
              items: [
                SalomonBottomBarItem(
                  icon: _buildItemContent(0, Icons.list, "Record", screenWidth),
                  title: SizedBox.shrink(),
                  selectedColor: Color.fromRGBO(46, 97, 47, 1),
                ),
                SalomonBottomBarItem(
                  icon: _buildItemContent(1, Icons.qr_code_scanner, "Scan QR", screenWidth),
                  title: SizedBox.shrink(),
                  selectedColor: Color.fromRGBO(46, 97, 47, 1),
                ),
                SalomonBottomBarItem(
                  icon: _buildItemContent(2, Icons.person, "Account", screenWidth),
                  title: SizedBox.shrink(),
                  selectedColor: Color.fromRGBO(46, 97, 47, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItemContent(int index, IconData icon, String title, double screenWidth) {
    bool isSelected = _selectedIndex == index;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.04, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: screenWidth * 0.08,
            color: isSelected ? Color.fromRGBO(0, 104, 55, 1) : Colors.white,
          ),
          if (isSelected)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.01),
              child: Text(
                title,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Color.fromRGBO(0, 104, 55, 1),
                  fontWeight: FontWeight.w700,
                  fontSize: screenWidth * 0.04,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
