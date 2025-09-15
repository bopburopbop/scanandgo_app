// ignore_for_file: avoid_print

import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/material.dart';
import '../services/google_drive_service.dart';
import '../services/google_slides_service.dart';
import 'auth_service.dart';
import 'dart:io';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class GoogleSheetsService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'https://www.googleapis.com/auth/drive',
      'https://www.googleapis.com/auth/spreadsheets',
    ],
  );

  Future<void> addStudentToSheet({
    required String name,
    required String idNumber,
    required String gradeLevel,
    required String section,
    required String gmail,
    required String slidesTemplateId,
  }) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Google Sign-In failed: User is null');
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null) {
        throw Exception('Google Sign-In failed: Access token is null');
      }

      final sheets.SheetsApi sheetsApi = sheets.SheetsApi(
        AuthService.createClient(googleAuth.accessToken!),
      );

      final drive.DriveApi driveApi = drive.DriveApi(
        AuthService.createClient(googleAuth.accessToken!),
      );

      final String studentSheetId = await _getOrCreateStudentSheet(
        driveApi,
        sheetsApi,
        gradeLevel,
        section,
      );

      final spreadsheet = await sheetsApi.spreadsheets.get(studentSheetId);
      final sheetTitle = spreadsheet.sheets?.first.properties?.title;
        if (sheetTitle == null) {
          throw Exception("Sheet title not found.");
        }

      final idColumnRange = '$sheetTitle!B:B';
      final idColumnResponse = await sheetsApi.spreadsheets.values.get(studentSheetId, idColumnRange);
      final existingIds = idColumnResponse.values?.expand((row) => row).toList() ?? [];

      if (existingIds.contains(idNumber)) {
        throw Exception('Student with ID $idNumber already exists');
      }

      final slidesService = GoogleSlidesService();
      final result = await slidesService.generateID(
        presentationId: slidesTemplateId,
        name: name,
        idNumber: idNumber,
        gradeLevel: gradeLevel,
        section: section,
      );

      final idPdf = result['pdfFile'] as File;
      final qrFileId = result['qrFileId'] as String;
      final duplicatedPresentationId = result['duplicatedPresentationId'] as String;


      final driveService = GoogleDriveService();
      final idPdfFileId = await driveService.uploadFile(
        idPdf,
        'ID Student-$idNumber.pdf', 
      );
      if (idPdfFileId == null) {
        throw Exception('Failed to upload ID PDF');
      }

      final idPdfUrl = 'https://drive.google.com/uc?export=view&id=$idPdfFileId';

      await sheetsApi.spreadsheets.values.append(
        sheets.ValueRange(values: [
          [name, idNumber, gradeLevel, section, gmail, idPdfUrl],
        ]),
        studentSheetId,
        'Sheet1!A:F',
        valueInputOption: 'USER_ENTERED',
      );

      final String distributionSpreadsheetId = await _getOrCreateDistributionSheet(driveApi, sheetsApi, gradeLevel, section);

      await sheetsApi.spreadsheets.values.append (
        sheets.ValueRange(values: [[name, idNumber, idPdfUrl]]),
        distributionSpreadsheetId,
        'Sheet1!A:C',
        valueInputOption: 'USER_ENTERED',
      );

      await driveApi.files.delete(duplicatedPresentationId);

      await driveApi.files.delete(qrFileId);

    } catch (e) {
      rethrow;
    }
  }
  Future<String> _getOrCreateStudentSheet(
    drive.DriveApi driveApi,
    sheets.SheetsApi sheetsApi,
    String gradeLevel,
    String section,
  ) async {
    final String sheetTitle = 'STUDENT LIST $gradeLevel - $section';

    final drive.FileList fileList = await driveApi.files.list(
      q: "mimeType='application/vnd.google-apps.spreadsheet' and name='$sheetTitle'",
      $fields: "files(id, name)",
    );

    if (fileList.files != null && fileList.files!.isNotEmpty) {
      return fileList.files!.first.id!;
    }

    final drive.File newSheet = drive.File()
      ..name = sheetTitle
      ..mimeType = 'application/vnd.google-apps.spreadsheet';

    final drive.File createdSheet = await driveApi.files.create(newSheet);
    final String newSheetId = createdSheet.id!;

    await sheetsApi.spreadsheets.values.update(
      sheets.ValueRange(values: [['Name', 'ID Number', 'Grade Level', 'Section', 'Parent Gmail', 'ID Url']]),
      newSheetId,
      'Sheet1!A1:F1',
      valueInputOption: 'USER_ENTERED',
    );
    return newSheetId;
  }

  Future<String> _getOrCreateDistributionSheet(
    drive.DriveApi driveApi,
    sheets.SheetsApi sheetsApi,
    String gradeLevel,
    String section,
  ) async {
    final String sheetTitle = 'ID $gradeLevel - $section'; 


    final drive.FileList fileList = await driveApi.files.list(
      q: "mimeType='application/vnd.google-apps.spreadsheet' and name='$sheetTitle'",
      $fields: "files(id, name)",
    );

    if (fileList.files != null && fileList.files!.isNotEmpty) {
      return fileList.files!.first.id!;
    }

    final drive.File newSheet = drive.File()
      ..name = sheetTitle
      ..mimeType = 'application/vnd.google-apps.spreadsheet';

    final drive.File createdSheet = await driveApi.files.create(newSheet);
    final String newSheetId = createdSheet.id!;

    await sheetsApi.spreadsheets.values.update(
      sheets.ValueRange(values: [['Name', 'ID Number', 'ID PDF']]),
      newSheetId,
      'Sheet1!A1:C1',
      valueInputOption: 'USER_ENTERED',
    );
    return newSheetId;
  }

  Future<void> markAttendance({
    required String attendanceSheetId,
    required String qrData,
    required String dateColumn,
    required TimeOfDay startTime,
    required int lateAllottedMinutes, 
  }) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw Exception('Google Sign-In failed: User is null');

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null) throw Exception('Google Sign-In failed: Access token is null');

      final sheets.SheetsApi sheetsApi = sheets.SheetsApi(AuthService.createClient(googleAuth.accessToken!));

      if (!qrData.contains(",")) {
        throw Exception("Invalid QR Code Format! Expected format: 'ID,Name'");
      }

      List<String> studentInfo = qrData.split(',');
      if (studentInfo.length != 2) throw Exception('Invalid QR code format');

      String studentId = studentInfo[1].trim();
      DateTime now = DateTime.now();

      DateTime startTimeToday = DateTime(now.year, now.month, now.day, startTime.hour, startTime.minute);
      DateTime lateThreshold = startTimeToday.add(Duration(minutes: lateAllottedMinutes));
      DateTime absentThreshold = startTimeToday.add(const Duration(minutes: 60));

      String status, statusMail;
      if (now.isBefore(startTimeToday)) {
        status = "OT";
        statusMail = "On-Time";
      } else if (now.isAfter(startTimeToday) && now.isBefore(lateThreshold)) {
        status = "OT";
        statusMail = "On-Time";
      } else if (now.isAfter(lateThreshold) && now.isBefore(absentThreshold)) {
        status = "L";
        statusMail = "Late";
      } else {
        status = "A";
        statusMail = "Absent";
      }

      final studentListResponse = await sheetsApi.spreadsheets.values.get(attendanceSheetId, 'Sheet1!A:C');
      final students = studentListResponse.values?.skip(1).toList() ?? []; 

      int rowIndex = students.indexWhere((row) => row.length > 1 && row[1] == studentId);
      if (rowIndex == -1) throw Exception("Student ID not found");

      rowIndex += 2; 

      String studentName = students[rowIndex - 2][0].toString(); 
      String studentEmail = students[rowIndex - 2].length > 2 ? students[rowIndex - 2][2].toString() : "No Email Found";

      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(values: [[status]]),
        attendanceSheetId,
        'Sheet1!${_getColumnLetter(int.parse(dateColumn))}$rowIndex',
        valueInputOption: 'USER_ENTERED',
      );

      if (studentEmail != "No Email Found") {
        await sendEmailNotification(studentEmail, studentName, statusMail, now);
      }

    } catch (e) {
      rethrow;
    }
  }

  Future<void> sendEmailNotification(String recipientEmail, String studentName, String status, DateTime timestamp) async {
    String username = "edsphere22@gmail.com";
    String password = "dlll dwlh yusb paab";

    final smtpServer = gmail(username, password);
    String formattedDate = DateFormat('MM/dd/yyyy').format(timestamp);
    String formattedTime = DateFormat('hh:mm a').format(timestamp);

    final message = Message()
      ..from = Address(username, "Scan And Go")
      ..recipients.add(recipientEmail)
      ..subject = "Attendance Notification for $studentName"
      ..text = "Student: $studentName\n"
          "Date: $formattedDate\n"
          "Time: $formattedTime\n"
          "Attendance Status: $status\n\n"
          "This automated message confirms that $studentName has been marked as $status.\n\n"
          "If you have any concerns, please contact the school administration.\n"
          "Thank you for using our attendance system.\n\n"
          "Scan & Go: QR Attendance App\n"
          "This is an automated message. Please do not reply.";
    try {
      final sendReport = await send(message, smtpServer);
      print("Email sent successfully: ${sendReport.toString()}");
    } catch (e) {
      print("Failed to send email: $e");
    }
  }

  Future<void> sendEmailNotificationAbsent(String recipientEmail, String studentName, String status, DateTime timestamp) async {
    String username = "edsphere22@gmail.com"; 
    String password = "dlll dwlh yusb paab"; 

    final smtpServer = gmail(username, password);
    String formattedDate = DateFormat('MM/dd/yyyy').format(timestamp);
    String formattedTime = DateFormat('hh:mm a').format(timestamp);

    final message = Message()
      ..from = Address(username, "Scan And Go")
      ..recipients.add(recipientEmail)
      ..subject = "Attendance Notification for $studentName"
      ..text = "Student: $studentName\n"
          "Date: $formattedDate\n"
          "Time: $formattedTime\n"
          "Attendance Status: $status\n\n"
          "This automated message confirms that $studentName has been marked as $status for not being able to scan within the class hours.\n\n"
          "If you have any concerns, please contact the school administration.\n"
          "Thank you for using our attendance system.\n\n"
          "Scan & Go: QR Attendance App\n"
          "This is an automated message. Please do not reply.";
    try {
      final sendReport = await send(message, smtpServer);
      print("Email sent successfully: ${sendReport.toString()}");
    } catch (e) {
      print("Failed to send email: $e");
    }
  }

  String _getColumnLetter(int columnIndex) {
    const letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    columnIndex  += 3;
    if (columnIndex <= 26) {
      return letters[columnIndex - 1];
    } else {
      int firstLetter = (columnIndex - 1) ~/ 26 - 1;
      int secondLetter = (columnIndex - 1) % 26;
      return letters[firstLetter] + letters[secondLetter];
    }
  }

Future<void> markAbsentForUnmarkedStudents({
  required String attendanceSheetId,
  required int dateColumnIndex,
}) async {
  try {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) throw Exception('Google Sign-In failed: User is null');

    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    if (googleAuth.accessToken == null) throw Exception('Google Sign-In failed: Access token is null');

    final sheets.SheetsApi sheetsApi = sheets.SheetsApi(AuthService.createClient(googleAuth.accessToken!));

    final String columnLetter = _getColumnLetter(dateColumnIndex);

    final columnDataResponse = await sheetsApi.spreadsheets.values.get(
      attendanceSheetId, 
      'Sheet1!${columnLetter}2:${columnLetter}101'
    );
    final columnData = columnDataResponse.values ?? [];

    final studentListResponse = await sheetsApi.spreadsheets.values.get(
      attendanceSheetId, 
      'Sheet1!A2:C101'
    );
    final studentData = studentListResponse.values ?? [];

    List<sheets.ValueRange> updateRequests = [];

    for (int i = 0; i < studentData.length; i++) {
      if (studentData[i].isEmpty || studentData[i].length < 2) continue;

      String studentName = studentData[i][0].toString(); // Name (Column A)
      String studentEmail = studentData[i].length > 2 ? studentData[i][2].toString() : "No Email Found"; // Gmail (Column C)

      bool isMarked = i < columnData.length &&
                      columnData[i].isNotEmpty &&
                      (columnData[i][0].toString().trim().toUpperCase() == "OT" ||
                       columnData[i][0].toString().trim().toUpperCase() == "L" ||
                       columnData[i][0].toString().trim().toUpperCase() == "A");

      if (!isMarked) {
        int rowIndex = i + 2;
        updateRequests.add(
          sheets.ValueRange(
            range: 'Sheet1!$columnLetter$rowIndex',
            values: [['A']]
          )
        );

        if (studentEmail != "No Email Found") {
          await sendEmailNotificationAbsent(studentEmail, studentName, "Absent", DateTime.now());
        }
      }
    }

    if (updateRequests.isNotEmpty) {
      await sheetsApi.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(
          data: updateRequests,
          valueInputOption: 'USER_ENTERED',
        ),
        attendanceSheetId,
      );
    }

  } catch (e) {
    rethrow;
  }
}

  Future<String> createAttendanceSheet({
    required String gradeLevel,
    required String section,
    required String month,
  }) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw Exception('Google Sign-In failed: User is null');

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null) throw Exception('Google Sign-In failed: Access token is null');

      final drive.DriveApi driveApi = drive.DriveApi(AuthService.createClient(googleAuth.accessToken!));
      final sheets.SheetsApi sheetsApi = sheets.SheetsApi(AuthService.createClient(googleAuth.accessToken!));

      final String newSheetName = 'ATTENDANCE $month $gradeLevel - $section';

      final String? existingSheetId = await _checkIfSheetExists(newSheetName);
      if (existingSheetId != null) {
        throw ('An attendance sheet with the name "$newSheetName" already exists.');
      }

      final drive.File newFile = drive.File()
        ..name = newSheetName
        ..mimeType = 'application/vnd.google-apps.spreadsheet';

      final drive.File createdSheet = await driveApi.files.create(newFile);
      final String newSheetId = createdSheet.id!;

      final List<String> headers = [
        'Name',
        'ID Number',
        'Parent Gmail',
        ...List.generate(31, (index) => '${index + 1}'),
        'On-Time',
        'Late',
        'Absences',
        month,
        'Daily OT',
        'Daily Late',
        'Daily Absences',
      ];

      final List<List<String>> monthColumn = [
        [month],
        ...List.generate(31, (index) => ['${index + 1}'])
      ];

      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(values: [headers]),
        newSheetId,
        'Sheet1!A1:AO1',
        valueInputOption: 'USER_ENTERED',
      );

      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(values: monthColumn),
        newSheetId,
        'Sheet1!AL1:AL32',
        valueInputOption: 'USER_ENTERED',
      );

      // Add conditional formatting
      final List<sheets.ConditionalFormatRule> conditionalFormatRules = [
        _createConditionalFormatRule("OT", "GREEN", "C2:AG101"),
        _createConditionalFormatRule("L", "YELLOW", "C2:AG101"),
        _createConditionalFormatRule("A", "RED", "C2:AG101"),
      ];

      // Overall tally formulas
    final List<List<String>> overallTallyFormulas = List.generate(100, (index) {
      final row = index + 2; 
      return [
        '=COUNTIF(D$row:AH$row, "OT")', 
        '=COUNTIF(D$row:AH$row, "L")',  
        '=COUNTIF(D$row:AH$row, "A")',  
      ];
    });

    await sheetsApi.spreadsheets.values.update(
      sheets.ValueRange(values: overallTallyFormulas),
      newSheetId,
      'Sheet1!AI2:AK101',
      valueInputOption: 'USER_ENTERED',
    );

    // Daily tally formulas
    final List<List<String>> dailyTallyFormulas = List.generate(31, (index) {
      final dateColumn = _getColumnLetter(index + 1); 
      return [
        '=COUNTIF($dateColumn:$dateColumn, "OT")', 
        '=COUNTIF($dateColumn:$dateColumn, "L")',  
        '=COUNTIF($dateColumn:$dateColumn, "A")',  
      ];
    });

    await sheetsApi.spreadsheets.values.update(
      sheets.ValueRange(values: dailyTallyFormulas),
      newSheetId,
      'Sheet1!AM2:AO32',
      valueInputOption: 'USER_ENTERED',
    );

      final sheets.BatchUpdateSpreadsheetRequest request = sheets.BatchUpdateSpreadsheetRequest(
        requests: conditionalFormatRules.map((rule) => sheets.Request(
          addConditionalFormatRule: sheets.AddConditionalFormatRuleRequest(
            rule: rule,
            index: 0,
          ),
        )).toList(),
      );

      await sheetsApi.spreadsheets.batchUpdate(request, newSheetId);
      
      return newSheetId;
    } catch (e) {
      rethrow;
    }
  }

  // Create conditional formatting rules
  sheets.ConditionalFormatRule _createConditionalFormatRule(String value, String color, String range) {
    return sheets.ConditionalFormatRule(
      ranges: [sheets.GridRange.fromJson({'sheetId': 0, 'startRowIndex': 1, 'endRowIndex': 101, 'startColumnIndex': 3, 'endColumnIndex': 34})],
      booleanRule: sheets.BooleanRule(
        condition: sheets.BooleanCondition(
          type: 'TEXT_EQ',
          values: [sheets.ConditionValue(userEnteredValue: value)],
        ),
        format: sheets.CellFormat(
          backgroundColor: _getColorFromString(color),
          textFormat: sheets.TextFormat(
            foregroundColor: _getColorFromString(color),
          ),
        ),
      ),
    );
  }

  sheets.Color _getColorFromString(String color) {
    switch (color.toUpperCase()) {
      case "GREEN":
        return sheets.Color(red: 0, green: 1, blue: 0, alpha: 1);
      case "YELLOW":
        return sheets.Color(red: 1, green: 1, blue: 0, alpha: 1);
      case "RED":
        return sheets.Color(red: 1, green: 0, blue: 0, alpha: 1);
      default:
        return sheets.Color(red: 1, green: 1, blue: 1, alpha: 1); 
    }
  }

   Future<String?> _checkIfSheetExists(String sheetName) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw Exception('Google Sign-In failed: User is null');

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null) throw Exception('Google Sign-In failed: Access token is null');

      final drive.DriveApi driveApi = drive.DriveApi(AuthService.createClient(googleAuth.accessToken!));

      final drive.FileList fileList = await driveApi.files.list(
        q: "mimeType='application/vnd.google-apps.spreadsheet' and name='$sheetName'",
        $fields: "files(id, name)",
      );

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        return fileList.files!.first.id; // Return the ID of the existing sheet
      }
      return null; 
    } catch (e) {
      rethrow;
    }
  }

  Future<void> insertStudentsIntoAttendanceSheet({
    required String attendanceSheetId,
    required String studentListId,
  }) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw Exception('Google Sign-In failed: User is null');

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null) throw Exception('Google Sign-In failed: Access token is null');

      final sheets.SheetsApi sheetsApi = sheets.SheetsApi(AuthService.createClient(googleAuth.accessToken!));
      final studentDataResponse = await sheetsApi.spreadsheets.values.get(studentListId, 'Sheet1!A:E');
      final studentData = studentDataResponse.values?.skip(1).toList() ?? [];

      if (studentData.isEmpty) {
        throw Exception("No student data found in the selected Student List.");
      }

      final List<List<String>> formattedData = studentData.map((row) {
        return [
          row[0].toString(), 
          row[1].toString(), 
          row.length > 4 ? row[4].toString() : ''
        ];
      }).toList();

      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(values: formattedData),
        attendanceSheetId,
        'Sheet1!A2',
        valueInputOption: 'USER_ENTERED',
      );

    } catch (e) {
      rethrow;
    }
  }
}