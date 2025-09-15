import 'package:flutter/material.dart';
import '../services/google_sheets_service.dart';
import '../services/google_drive_service.dart';

class AddAttendanceSheetForm extends StatefulWidget {
  const AddAttendanceSheetForm({super.key});

  @override
  AddAttendanceSheetFormState createState() => AddAttendanceSheetFormState();
}

enum SnackBarType { success, error, warning, info }

void _showCustomSnackBar(BuildContext context, String message, SnackBarType type, {
  SnackBarPosition position = SnackBarPosition.bottom,
  Duration duration = const Duration(seconds: 3),
}) {
  final snackBarColor = _getSnackBarColor(type);
  
  final snackBar = SnackBar(
    content: Text(
      message,
      style: const TextStyle(color: Colors.white),
    ),
    backgroundColor: snackBarColor,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
    margin: EdgeInsets.only(
      bottom: position == SnackBarPosition.bottom ? 20 : 0,
      top: position == SnackBarPosition.top ? 20 : 0,
      left: 20,
      right: 20,
    ),
    duration: duration,
  );

  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}

enum SnackBarPosition { top, bottom }

Color _getSnackBarColor(SnackBarType type) {
  switch (type) {
    case SnackBarType.success:
      return const Color.fromARGB(255, 48, 48, 48);
    case SnackBarType.error:
      return Colors.red;
    case SnackBarType.warning:
      return Colors.orange;
    case SnackBarType.info:
      return Colors.blue;
  }
}

class AddAttendanceSheetFormState extends State<AddAttendanceSheetForm> {
  final _formKey = GlobalKey<FormState>();
  final _gradeLevelController = TextEditingController();
  final _sectionController = TextEditingController();
  String? _selectedMonth;

  String? _studentListId;
  String? _studentListName;
  bool _isLoading = false;

  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  String _focusedField = '';
  final _gradeLevelFocus = FocusNode();
  final _sectionFocus = FocusNode();

  @override
  void initState() {
    super.initState();

    _gradeLevelFocus.addListener(() => _updateFocusedField(_gradeLevelFocus, 'gradeLevel'));
    _sectionFocus.addListener(() => _updateFocusedField(_sectionFocus, 'section'));
  }

  @override
  void dispose() {
    _gradeLevelFocus.dispose();
    _sectionFocus.dispose();
    super.dispose();
  }

  void _updateFocusedField(FocusNode node, String fieldName) {
    setState(() {
      _focusedField = node.hasFocus ? fieldName : '';
    });
  }

  Future<void> _pickStudentList() async {
    setState(() => _isLoading = true);
    final spreadsheet = await GoogleDriveService().pickSpreadsheet(context);
    if (spreadsheet != null) {
      setState(() {
        _studentListId = spreadsheet['id'];
        _studentListName = spreadsheet['name'];
      });
    }
    setState(() => _isLoading = false);
  }


  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate() && _studentListId != null) {
      setState(() => _isLoading = true);
      try {
        // Step 1: Create Attendance Sheet
        final String newAttendanceSheetId = await GoogleSheetsService().createAttendanceSheet(
          gradeLevel: _gradeLevelController.text.trim(),
          section: _sectionController.text.trim(),
          month: _selectedMonth!,
        );

        // Step 2: Copy Students into New Attendance Sheet
        await GoogleSheetsService().insertStudentsIntoAttendanceSheet(
          attendanceSheetId: newAttendanceSheetId,
          studentListId: _studentListId!,
        );
        if (!mounted) return;
          _showCustomSnackBar(context, 'Attendance Sheet created succesfully!', SnackBarType.success);
        Navigator.pop(context);
      } catch (e) {
          _showCustomSnackBar(context, 'Failed to create Attendance Sheet: $e', SnackBarType.error);
      }
      setState(() => _isLoading = false);
    } else {
        _showCustomSnackBar(
        context, 
        'Please fill all fields and select a Student List', 
        SnackBarType.warning
      );
    }
  }
  
  Widget _buildTextField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String fieldName,
    required String label,
    required String errorMessage,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: label,
            helperText: _focusedField == fieldName ? 'No extra spaces' : null,
          ),
          validator: (value) {
            if (value!.trim().isEmpty) return errorMessage;
            if (value.contains('  ')) return 'No extra spaces allowed';
            return null;
          },
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Add Monthly Attendance Sheet',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
          ),
          content: const SingleChildScrollView(
            child: Text(
              '- Generates a new Attendance Sheet for tracking attendance.\n\n'
              '- Ensure a Student List is created before proceeding.\n\n'
              '- Each attendance sheet is categorized by Month and Grade/Section.\n\n',
              style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w400, fontSize: 16, height: 1.4),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'OK',
                style: TextStyle(fontSize: 16, fontFamily: 'Poppins', color: Color.fromRGBO(0, 104, 55, 1)),
              ),
            ),
          ],
        );
      },
    );
  }

  final gradientColors = [
  const Color.fromRGBO(58, 156, 66, 1),
  const Color.fromRGBO(13, 104, 42, 1),
  ];

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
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
        title: Text(
          'Add Monthly Attendance Sheet',
          style: TextStyle(
            fontFamily: 'Michroma',
            fontSize: screenWidth * 0.045,
            color: Colors.white,
          ),
        ),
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
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.06,
          vertical: screenHeight * 0.02,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: screenHeight * 0.04),

              Container(
                padding: EdgeInsets.only(top: 12, bottom: 38, right: 16, left: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 6,
                      spreadRadius: 2,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildTextField(
                      controller: _gradeLevelController,
                      focusNode: _gradeLevelFocus,
                      fieldName: 'gradeLevel',
                      label: 'Grade Level',
                      errorMessage: 'Grade Level is required',
                    ),
                    _buildTextField(
                      controller: _sectionController,
                      focusNode: _sectionFocus,
                      fieldName: 'section',
                      label: 'Section',
                      errorMessage: 'Section is required',
                    ),
                    DropdownButtonFormField<String>(
                      value: _selectedMonth,
                      decoration: const InputDecoration(labelText: 'Month'),
                      items: _months.map((String month) {
                        return DropdownMenuItem<String>(
                          value: month,
                          child: Text(
                            month,
                            style: TextStyle(fontSize: screenWidth * 0.04),
                          ),
                        );
                      }).toList(),
                      onChanged: (String? value) {
                        setState(() {
                          _selectedMonth = value;
                        });
                      },
                      validator: (value) => value == null ? 'Month is required' : null,
                    ),
                  ],
                ),
              ),
              SizedBox(height: screenHeight * 0.05),

              SizedBox(
                width: screenWidth * 0.7, 
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _pickStudentList,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromRGBO(0, 104, 55, 1),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      vertical: screenHeight * 0.025, 
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : Text(
                          'Pick Student List',
                          style: TextStyle(fontSize: screenWidth * 0.045),
                        ),
                ),
              ),
              if (_studentListName != null)
                ListTile(
                  title: const Text('Selected Student List'),
                  subtitle: Text(_studentListName!),
                ),
              SizedBox(height: screenHeight * 0.02),

              SizedBox(
                width: screenWidth * 0.7,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromRGBO(0, 104, 55, 1),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      vertical: screenHeight * 0.025,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : Text(
                          'Create Attendance Sheet',
                          style: TextStyle(fontSize: screenWidth * 0.045),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}