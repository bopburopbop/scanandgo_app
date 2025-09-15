import 'package:flutter/material.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:google_sign_in/google_sign_in.dart';
import 'auth_service.dart';
import 'dart:async';
import 'dart:io';

class GoogleDriveService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'https://www.googleapis.com/auth/drive',
      'https://www.googleapis.com/auth/spreadsheets',
      'https://www.googleapis.com/auth/presentations',
    ],
  );

  Future<Map<String, String>?> pickSpreadsheet(BuildContext context) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final drive.DriveApi driveApi = drive.DriveApi(
        AuthService.createClient(googleAuth.accessToken!),
      );

      final drive.FileList fileList = await driveApi.files.list(
        q: "mimeType='application/vnd.google-apps.spreadsheet'",
        $fields: "files(id, name)",
      );

      if (fileList.files!.isEmpty && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No spreadsheets found in your Google Drive')),
        );
        return null;
      }

      if (!context.mounted) return null;

      final selectedFile = await showDialog<drive.File>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text(
              'Select a Google Spreadsheet',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: fileList.files!.length,
                itemBuilder: (context, index) {
                  final file = fileList.files![index];

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: ListTile(
                      contentPadding: EdgeInsets.all(12),
                      leading: Icon(
                        Icons.insert_drive_file_rounded,
                        color: Color.fromARGB(255, 52, 141, 59),
                        size: 30,
                      ),
                      title: Text(
                        file.name!,
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                      ),
                      onTap: () => Navigator.pop(context, file),
                    ),
                  );
                },
              ),
            ),
          );
        },
      );

      if (selectedFile != null) {
        return {
          'id': selectedFile.id!,
          'name': selectedFile.name!,
        };
      }
      return null;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick spreadsheet')),
        );
      }
      return null;
    }
  }

  Future<Map<String, String>?> pickSlidesTemplate(BuildContext context) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final drive.DriveApi driveApi = drive.DriveApi(
        AuthService.createClient(googleAuth.accessToken!),
      );

      final drive.FileList fileList = await driveApi.files.list(
        q: "mimeType='application/vnd.google-apps.presentation'",
        $fields: "files(id, name)",
      );

      if (fileList.files!.isEmpty && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No Google Slides files found in your Google Drive')),
        );
        return null;
      }

      if(!context.mounted) return null;

      final selectedFile = await showDialog<drive.File>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Select a Google Slide',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: fileList.files!.length,
              itemBuilder: (context, index) {
                final file = fileList.files![index];

                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                  margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: ListTile(
                    contentPadding: EdgeInsets.all(12),
                    leading: Icon(
                      Icons.insert_drive_file_rounded,
                      color: Colors.yellow,
                      size: 30,
                    ),
                    title: Text(
                      file.name!,
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    onTap: () => Navigator.pop(context, file),
                  ),
                );
              },
            ),
          ),
        );
      },
    );

      if (selectedFile != null) {
        return {
          'id': selectedFile.id!,
          'name': selectedFile.name!,
        };
      }
      return null;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick Google Slides template')),
        );
      }
      return null;
    }
  }

  Future<String?> uploadFile(File file, String fileName, {String? folderId}) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final drive.DriveApi driveApi = drive.DriveApi(
        AuthService.createClient(googleAuth.accessToken!),
      );

      final drive.File driveFile = drive.File()
        ..name = fileName
        ..parents = folderId != null ? [folderId] : ['root'];

      final response = await driveApi.files.create(
        driveFile,
        uploadMedia: drive.Media(file.openRead(), file.lengthSync()),
      );

      return response.id;
    } catch (e) {
      return null;
    }
  }

  Future<List<Map<String, String>>> getSpreadsheets({bool refresh = false}) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw Exception('Google Sign-In failed: User is null');

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null) throw Exception('Google Sign-In failed: Access token is null');

      final drive.DriveApi driveApi = drive.DriveApi(AuthService.createClient(googleAuth.accessToken!));

      final drive.FileList fileList = await driveApi.files.list(
        q: "mimeType='application/vnd.google-apps.spreadsheet'",
        $fields: "files(id, name)",
      );

      if (refresh) {
        await Future.delayed(Duration(seconds: 2));
      }

      return fileList.files
              ?.map((file) => {'id': file.id!, 'name': file.name ?? 'Unnamed Spreadsheet'})
              .toList() ??
          [];
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteFile(String fileId) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw Exception('Google Sign-In failed: User is null');

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null) throw Exception('Google Sign-In failed: Access token is null');

      final drive.DriveApi driveApi = drive.DriveApi(AuthService.createClient(googleAuth.accessToken!));

      await driveApi.files.delete(fileId);
    } catch (e) {
      throw ("Error deleting file: $e");
    }
  }
}