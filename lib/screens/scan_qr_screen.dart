import 'package:flutter/material.dart';
import 'package:simple_shadow/simple_shadow.dart';
import '../screens/camera_screen.dart';

class ScanQRScreen extends StatefulWidget {
  const ScanQRScreen({super.key});

  @override
  QRScanScreenState createState() => QRScanScreenState();
}

class QRScanScreenState extends State<ScanQRScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true; // Keep the state alive

  @override
  Widget build(BuildContext context) {
    super.build(context); 
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.translate(
              offset: Offset(0, -screenHeight * 0.05), 
              child: SimpleShadow(
                opacity: 0.1,
                color: const Color.fromARGB(255, 0, 0, 0),
                offset: Offset(0, 0),
                sigma: 10,
                child: Image.asset(
                  'assets/Scan-image.png',
                  width: screenWidth * 0.7,
                  height: screenWidth * 0.7,
                ),
              ),
            ),
            SizedBox(height: screenHeight * 0.05),
            Transform.translate(
              offset: Offset(0, -screenHeight * 0.05),
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CameraScreen()),
                  );
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white, 
                  foregroundColor: Color.fromRGBO(0, 104, 55, 1), 
                  side: BorderSide(
                    color: Color.fromRGBO(0, 104, 55, 1), 
                    width: 2,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.18,
                    vertical: screenHeight * 0.02,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: Text(
                  "Start Scanning",
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: screenWidth * 0.045,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}