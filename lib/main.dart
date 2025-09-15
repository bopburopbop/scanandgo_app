import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR Attendance App',
      theme: ThemeData(
        fontFamily: 'Poppins', // Default font family
        primaryColor: Color.fromRGBO(0, 104, 55, 1),
        colorScheme: ColorScheme.light(
          primary: Color.fromRGBO(0, 104, 55, 1), // AppBar, buttons, etc.
          secondary: Color.fromRGBO(46, 97, 47, 1), // Floating button, highlights
        ),
        scaffoldBackgroundColor: Colors.white,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Color.fromRGBO(0, 104, 55, 1),
            foregroundColor: Colors.white,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: Color.fromRGBO(0, 104, 55, 1),
          ),
        ),
      ),
      home: LoginScreen(),
    );
  }
}