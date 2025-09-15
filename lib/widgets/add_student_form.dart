import 'package:flutter/material.dart';
import '../services/google_drive_service.dart';
import '../services/google_sheets_service.dart';

class AddStudentForm extends StatefulWidget {
  const AddStudentForm({super.key});

  @override
  AddStudentFormState createState() => AddStudentFormState();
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

class AddStudentFormState extends State<AddStudentForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _idNumberController = TextEditingController();
  final _gradeLevelController = TextEditingController();
  final _sectionController = TextEditingController();
  final _gmailController = TextEditingController();

  String? _slidesTemplateId;
  String? _slidesTemplateName;
  bool _isLoading = false;
  String _focusedField = '';

  final _nameFocus = FocusNode();
  final _idNumberFocus = FocusNode();
  final _gradeLevelFocus = FocusNode();
  final _sectionFocus = FocusNode();
  final _gmailFocus = FocusNode();

  final gradientColors = [
  const Color.fromRGBO(58, 156, 66, 1),
  const Color.fromRGBO(13, 104, 42, 1),
  ];

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(() => _updateFocusedField(_nameFocus, 'name'));
    _idNumberFocus.addListener(() => _updateFocusedField(_idNumberFocus, 'idNumber'));
    _gradeLevelFocus.addListener(() => _updateFocusedField(_gradeLevelFocus, 'gradeLevel'));
    _sectionFocus.addListener(() => _updateFocusedField(_sectionFocus, 'section'));
    _gmailFocus.addListener(() => _updateFocusedField(_gmailFocus, 'gmail'));
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _idNumberFocus.dispose();
    _gradeLevelFocus.dispose();
    _sectionFocus.dispose();
    _gmailFocus.dispose();
    super.dispose();
  }

  void _updateFocusedField(FocusNode node, String fieldName) {
    setState(() {
      _focusedField = node.hasFocus ? fieldName : '';
    });
  }

  Future<void> _pickSlidesTemplate() async {
    setState(() => _isLoading = true);
    final slidesTemplate = await GoogleDriveService().pickSlidesTemplate(context);
    if (slidesTemplate != null) {
      setState(() {
        _slidesTemplateId = slidesTemplate['id'];
        _slidesTemplateName = slidesTemplate['name'];
      });
    }
    setState(() => _isLoading = false);
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate() && _slidesTemplateId != null) {
      setState(() => _isLoading = true);
      try {
        await GoogleSheetsService().addStudentToSheet(
          name: _nameController.text.trim(),
          idNumber: _idNumberController.text.trim(),
          gradeLevel: _gradeLevelController.text.trim(),
          section: _sectionController.text.trim(),
          gmail: _gmailController.text.trim(),
          slidesTemplateId: _slidesTemplateId!,
        );
        if (!mounted) return;
          _showCustomSnackBar(context, 'Student added successfully', SnackBarType.success);
        Navigator.pop(context);
      } catch (e) {
          _showCustomSnackBar(context, 'Failed to add student: $e', SnackBarType.error);
        }
      setState(() => _isLoading = false);
    } else {
        _showCustomSnackBar(
        context, 
        'Please fill all fields and select an ID template', 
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
            'Add Student',
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: const Text(
              '- Register a student by entering details.\n\n'
              '- The app will add students to a designated Student List Spreadsheet, organized by Grade - Strand & Section.\n\n'
              '- Registered Students will have their customized ID with their QR Code.\n\n'
              '- A separate Spreadsheet will be created for the distribution of ID.',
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
          'Add Student',
          style: TextStyle(
            fontFamily: 'Michroma',
            fontSize: screenWidth * 0.05,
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
              SizedBox(height: screenHeight * 0.03),

              Container(
                padding: EdgeInsets.only(top: 12, bottom: 28, right: 16, left: 16),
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
                      controller: _nameController,
                      focusNode: _nameFocus,
                      fieldName: 'name',
                      label: 'Name',
                      errorMessage: 'Name is required',
                    ),
                    _buildTextField(
                      controller: _idNumberController,
                      focusNode: _idNumberFocus,
                      fieldName: 'idNumber',
                      label: 'ID Number',
                      errorMessage: 'ID Number is required',
                    ),
                    _buildTextField(
                      controller: _gradeLevelController,
                      focusNode: _gradeLevelFocus,
                      fieldName: 'gradeLevel',
                      label: 'Grade Level/Strand',
                      errorMessage: 'Grade Level is required',
                    ),
                    _buildTextField(
                      controller: _sectionController,
                      focusNode: _sectionFocus,
                      fieldName: 'section',
                      label: 'Section',
                      errorMessage: 'Section is required',
                    ),
                    _buildTextField(
                      controller: _gmailController,
                      focusNode: _gmailFocus,
                      fieldName: 'gmail',
                      label: 'Parent/Guardian Gmail',
                      errorMessage: 'Gmail is required',
                    ),
                  ],
                ),
              ),
              SizedBox(height: screenHeight * 0.05),

              SizedBox(
                width: screenWidth * 0.7,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _pickSlidesTemplate,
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
                          'Pick ID Template',
                          style: TextStyle(fontSize: screenWidth * 0.045),
                        ),
                ),
              ),

              if (_slidesTemplateName != null)
                ListTile(
                  title: const Text('Selected ID Template'),
                  subtitle: Text('Name: $_slidesTemplateName'),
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
                          'Add Student',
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
