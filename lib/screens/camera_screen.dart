import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:intl/intl.dart';
import '../services/google_drive_service.dart';
import '../services/google_sheets_service.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  CameraScreenState createState() => CameraScreenState();
}

class QRScannerOverlayPainter extends CustomPainter {
  final double scanBoxSize;
  final double scanBoxTop;
  final double borderRadius;

  QRScannerOverlayPainter({
    required this.scanBoxSize,
    required this.scanBoxTop,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final dimPaint = Paint()
      ..color = const Color.fromARGB(128, 0, 0, 0)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = const Color.fromARGB(255, 255, 255, 255)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final fullScreenRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final scanBoxRect = Rect.fromLTWH(
      (size.width - scanBoxSize) / 2,
      scanBoxTop,
      scanBoxSize,
      scanBoxSize,
    );

    final fullScreenPath = Path()..addRect(fullScreenRect);
    final scanBoxPath = Path()
      ..addRRect(RRect.fromRectAndRadius(scanBoxRect, Radius.circular(borderRadius)));

    final finalPath = Path.combine(PathOperation.difference, fullScreenPath, scanBoxPath);
    canvas.drawPath(finalPath, dimPaint);

    final double cornerSize = scanBoxSize * 0.15;
    final double radius = cornerSize * 0.5;

    final path = Path();

    path.moveTo(scanBoxRect.left + cornerSize, scanBoxRect.top);
    path.lineTo(scanBoxRect.left + radius, scanBoxRect.top);
    path.arcToPoint(
      Offset(scanBoxRect.left, scanBoxRect.top + radius),
      radius: Radius.circular(radius),
      clockwise: false,
    );
    path.lineTo(scanBoxRect.left, scanBoxRect.top + cornerSize);

    path.moveTo(scanBoxRect.left, scanBoxRect.bottom - cornerSize);
    path.lineTo(scanBoxRect.left, scanBoxRect.bottom - radius);
    path.arcToPoint(
      Offset(scanBoxRect.left + radius, scanBoxRect.bottom),
      radius: Radius.circular(radius),
      clockwise: false,
    );
    path.lineTo(scanBoxRect.left + cornerSize, scanBoxRect.bottom);

    path.moveTo(scanBoxRect.right - cornerSize, scanBoxRect.top);
    path.lineTo(scanBoxRect.right - radius, scanBoxRect.top);
    path.arcToPoint(
      Offset(scanBoxRect.right, scanBoxRect.top + radius),
      radius: Radius.circular(radius),
      clockwise: true,
    );
    path.lineTo(scanBoxRect.right, scanBoxRect.top + cornerSize);

    path.moveTo(scanBoxRect.right, scanBoxRect.bottom - cornerSize);
    path.lineTo(scanBoxRect.right, scanBoxRect.bottom - radius);
    path.arcToPoint(
      Offset(scanBoxRect.right - radius, scanBoxRect.bottom),
      radius: Radius.circular(radius),
      clockwise: true,
    );
    path.lineTo(scanBoxRect.right - cornerSize, scanBoxRect.bottom);

    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return true;
  }
}

class CameraScreenState extends State<CameraScreen> {
  String? _attendanceSheetId;
  String? _attendanceSheetName;
  String _selectedDate = DateFormat('d').format(DateTime.now());
  TimeOfDay _selectedStartTime = TimeOfDay(hour: 8, minute: 0);
  bool _isProcessing = false;
  bool _showMarkAbsentButton = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _checkMarkAbsentButtonVisibility();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _pickAttendanceSheet() async {
    final spreadsheet = await GoogleDriveService().pickSpreadsheet(context);
    if (spreadsheet != null) {
      setState(() {
        _attendanceSheetId = spreadsheet['id'];
        _attendanceSheetName = spreadsheet['name'];
      });
    }
  }

  Future<void> _pickStartTime(BuildContext context) async {
  final TimeOfDay? pickedTime = await showTimePicker(
    context: context,
    initialTime: _selectedStartTime,
    builder: (BuildContext context, Widget? child) {
      return Theme(
        data: ThemeData.light().copyWith(
          primaryColor: const Color.fromRGBO(0, 104, 55, 1), // Main theme color
          colorScheme: ColorScheme.light(
            primary: const Color.fromRGBO(0, 104, 55, 1),    // AppBar and active elements
            onPrimary: Colors.white,                         // Text/icons on primary color
            secondary: const Color.fromRGBO(46, 97, 47, 1),  // Highlight color
            onSecondary: Colors.white,
            surface: Colors.white,                           // Background
            onSurface: Colors.black,                         // Text/icons on background
          ),
          timePickerTheme: TimePickerThemeData(
            backgroundColor: Colors.white,
            hourMinuteColor: WidgetStateColor.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                // Highlight color for selected hour/minute
                return const Color.fromARGB(255, 52, 141, 59); 
              }
              return Colors.green.shade50;
            }),
            hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
              // Text color based on state (hour or minute)
              if (states.contains(WidgetState.selected)) {
                return Colors.white;
              }
              return Colors.black;
            }),
            dayPeriodColor: Color.fromARGB(255, 52, 141, 59),
            dayPeriodBorderSide: BorderSide(
              color: Color.alphaBlend(
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 1, red: 0, green: 0.408, blue: 0.216),
                Theme.of(context).colorScheme.surface,
              ),
            ),
            dialHandColor: Color.fromARGB(255, 52, 141, 59), 
            dialBackgroundColor: Colors.green.shade50, 
            entryModeIconColor: const Color.fromRGBO(0, 104, 55, 1),
          ),

          textTheme: const TextTheme(
            titleLarge: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w400,
              color: Colors.black,
              fontFamily: 'Poppins', // Font for title
            ),
            bodyLarge: TextStyle(
              fontFamily: 'Rubik', // Font for hour/minute
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.black,
            ),
            bodyMedium: TextStyle(
              fontFamily: 'Rubik', // Font for AM/PM
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.black,
            ),
            labelLarge: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              fontFamily: 'Rubik', // Font for buttons
            ),
          ),
          buttonTheme: const ButtonThemeData(
            textTheme: ButtonTextTheme.primary,
            buttonColor: Color.fromRGBO(0, 104, 55, 1),
          ),
        ),
        child: child!,
      );
    },
  );

  if (pickedTime != null) {
    setState(() {
      _selectedStartTime = pickedTime;
    });
    _checkMarkAbsentButtonVisibility();
  }
}

  void _checkMarkAbsentButtonVisibility() {
    final now = DateTime.now();
    final startDateTime = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedStartTime.hour,
      _selectedStartTime.minute,
    );

    final differenceInMinutes = now.difference(startDateTime).inMinutes;

    setState(() {
      _showMarkAbsentButton = differenceInMinutes >= 60;
    });
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _checkMarkAbsentButtonVisibility();
    });
  }

  Future<void> _markStudentsAbsent() async {
    try {
      if (_attendanceSheetId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an attendance sheet first.')),
        );
        return;
      }

      await GoogleSheetsService().markAbsentForUnmarkedStudents(
        attendanceSheetId: _attendanceSheetId!,
        dateColumnIndex: int.parse(_selectedDate),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marked unscanned students as absent.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error marking absent: $e')),
      );
    }
  }

  Future<void> _processQRCode(String qrData) async {
    if (_attendanceSheetId == null || _isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      await GoogleSheetsService().markAttendance(
        attendanceSheetId: _attendanceSheetId!,
        qrData: qrData,
        dateColumn: _selectedDate,
        startTime: _selectedStartTime,
        lateAllottedMinutes: _lateAllottedMinutes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance marked successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error marking attendance: $e')),
      );
    }

    setState(() => _isProcessing = false);
  }

  int _lateAllottedMinutes = 15; 

Future<void> _pickLateAllottedTime(BuildContext context) async {
  int? newTime = await showDialog<int>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text("Set Late Allotted Time"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Enter the number of minutes after the start time to consider a student late."),
            const SizedBox(height: 8),
            TextField(
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Minutes"),
              onSubmitted: (value) {
                int minutes = int.tryParse(value) ?? 15; 
                Navigator.of(context).pop(minutes);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text("Cancel"),
          ),
        ],
      );
    },
  );

  if (newTime != null) {
    setState(() {
      _lateAllottedMinutes = newTime;
    });
  }
}

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('How to Use QR Scanner', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Text(
              '1. Select Attendance Sheet:\n'
              '   - Select an Attendance Record spreadsheet first.\n\n'
              '2. Set Date & Start Time:\n'
              '   - Choose the session\'s date and start time.\n\n'
              '3. Scan QR Codes:\n'
              '   - Hold the QR code in front of the camera until detected.\n\n'
              '4. Mark Absent:\n'
              '   - If students fail to scan after an 1 hour, tap "Mark Students as Absent".\n\n'
              'Ensure you have selected the correct sheet before scanning.',
              style: const TextStyle(fontFamily: 'Poppins',fontWeight: FontWeight.w400, fontSize: 16, height: 1.4),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK', style: TextStyle(fontSize: 16 ,fontFamily: 'Poppins', color: Color.fromRGBO(0, 104, 55, 1))),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;
    
    double bottomSectionHeight = _attendanceSheetName != null ? 200.0 : 140.0;

    final gradientColors = [
      Color.fromRGBO(58, 156, 66, 1),
      Color.fromRGBO(13, 104, 42, 1),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
          ),
        ),
        title: const Text('Scan QR', style: TextStyle(fontFamily: 'Michroma',fontSize: 20, color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: Colors.white),
            onPressed: () => _showHelpDialog(context),
          ),
        ],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Stack(
        children: [
          if (_attendanceSheetId != null)
            Stack(
              children: [
                MobileScanner(
                  onDetect: (capture) {
                    final qrData = capture.barcodes.first.rawValue;
                    if (qrData != null) {
                      _processQRCode(qrData);
                    }
                  },
                ),

                // QR Scanner Overlay with Dimmed Background & Corner Borders
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      double scanBoxSize = constraints.maxWidth * 0.8;
                      double scanBoxTop = constraints.maxHeight * 0.195; // Adjust position

                      return CustomPaint(
                        size: Size(constraints.maxWidth, constraints.maxHeight),
                        painter: QRScannerOverlayPainter(
                          scanBoxSize: scanBoxSize,
                          scanBoxTop: scanBoxTop,
                          borderRadius: 20.0,
                        ),
                      );
                    },
                  ),
                ),
              ],
            )

            else
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: screenHeight * 0.08,
                    color: const Color.fromARGB(130, 244, 67, 54),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'No Spreadsheet Selected',
                    style: TextStyle(
                      fontSize: screenWidth * 0.05,
                      fontWeight: FontWeight.bold,
                      color: const Color.fromARGB(130, 66, 66, 66),
                    ),
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'Please select an attendance spreadsheet to start scanning QR codes',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: screenWidth * 0.04,
                        color: const Color.fromARGB(130, 117, 117, 117),
                      ),
                    ),
                  ),
                  SizedBox(height: 24),
                  Icon(
                    Icons.arrow_downward,
                    size: 30,
                    color: Color.fromARGB(130, 117, 117, 117),
                  ),
                ],
              ),
            ),

          // Attendance Sheet & Settings
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: screenHeight * 0.02,
                bottom: screenHeight * 0.02,
                right: screenWidth * 0.06,
                left: screenWidth * 0.06,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: _pickAttendanceSheet,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 52, 141, 59),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: screenWidth * 0.1,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text('Select Attendance Sheet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),),
                  ),
                  if (_attendanceSheetName != null)
                    ListTile(
                      title: const Text('Selected Attendance Sheet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      subtitle: Text(_attendanceSheetName!, style: const TextStyle(color: Color.fromARGB(255, 114, 114, 114), fontFamily: 'Roboto', fontSize: 12)),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      const Text('Day:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      DropdownButton<String>(
                        underline: Container(),
                        value: _selectedDate,
                        items: List.generate(31, (index) {
                          return DropdownMenuItem(
                            value: '${index + 1}',
                            child: Text('${index + 1}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color.fromRGBO(0, 104, 55, 1)),),
                          );
                        }),
                        dropdownColor: Colors.white,
                        onChanged: (value) {
                          setState(() => _selectedDate = value!);
                        },
                      ),
                    ],
                  ),
                  Row (
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Start Time:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      TextButton(
                        onPressed: () => _pickStartTime(context),
                        child: Text(
                          _selectedStartTime.format(context),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color.fromRGBO(0, 104, 55, 1)),
                        ),
                      ),
                      const Text('Late After:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      TextButton(
                        onPressed: () => _pickLateAllottedTime(context),
                        child: Text(
                          "$_lateAllottedMinutes min",
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.red),
                        ),
                      ),

                    ],
                  ),
                ],
              ),
            ),
          ),

          // Floating Mark Absent Button
          if (_showMarkAbsentButton)
            Positioned(
              bottom: bottomSectionHeight + (bottomSectionHeight * 0.4), 
              left: screenWidth * 0.145,
              right: screenWidth * 0.145,
              child: ElevatedButton(
                onPressed: _markStudentsAbsent,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: const Text('Mark Students as Absent',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}