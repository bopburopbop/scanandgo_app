import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'login_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  Future<void> _signOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!context.mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => LoginScreen()),
      );
    } catch (e) {
      throw ("Error signing out: $e");
    }
  }

  void _showAboutDialog(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            'About Scan & Go',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Scan & Go is a simple and efficient QR-based attendance tracking app. "
                "Integrated with Google Services, it allows faculty members to mark student attendance seamlessly. "
                "Developed with ease-of-use and accuracy in mind.",
                textAlign: TextAlign.justify,
                style: TextStyle(fontFamily: 'Poppins', fontSize: screenWidth * 0.045, fontWeight: FontWeight.w400),
              ),
              SizedBox(height: 20),
              Text(
                'For inquiries, contact:',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Poppins', fontSize: screenWidth * 0.035, fontWeight: FontWeight.bold),
              ),
              Text(
                'roshedrei@gmail.com',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Poppins', fontSize: screenWidth * 0.035, fontWeight: FontWeight.bold, color: Colors.blue),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close',
                style: TextStyle(fontSize: screenWidth * 0.045,fontFamily: 'Poppins', fontWeight: FontWeight.w300, color:Color.fromRGBO(48, 48, 48, 1),),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.08),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (user != null) ...[
              Container(
                padding: EdgeInsets.all(screenWidth * 0.08),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      user!.displayName ?? 'User Name',
                      style: TextStyle(
                        fontSize: screenWidth * 0.07, 
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                        color: Color.fromRGBO(48, 48, 48, 1),
                      ),
                    ),
                    SizedBox(height: 0.1),
                    Text(
                      user!.email ?? 'No email available',
                      style: TextStyle(fontSize: screenWidth * 0.04, color: Colors.grey[700]),
                    ),
                    SizedBox(height: screenHeight * 0.02),
                    Divider(thickness: 1, color: Colors.grey[300]),
                    SizedBox(height: screenHeight * 0.02),
                    SizedBox(
                      width: double.infinity, 
                      child: ElevatedButton(
                        onPressed: () => _signOut(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color.fromRGBO(58, 156, 66, 1),
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 12), 
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Text(
                          'Sign Out',
                          style: TextStyle(
                            fontSize: screenWidth * 0.04,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: screenHeight * 0.05),

              TextButton(
                onPressed: () => _showAboutDialog(context),
                child: Text(
                  'About Scan & Go',
                  style: TextStyle(
                    fontSize: screenWidth * 0.04,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Quicksand',
                    color: Color.fromRGBO(58, 156, 66, 1),
                  ),
                ),
              ),
              SizedBox(height:  screenHeight * 0.08)
            ] else ...[
              Text(
                'Not signed in',
                style: TextStyle(fontSize: screenWidth * 0.05, fontWeight: FontWeight.bold),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
