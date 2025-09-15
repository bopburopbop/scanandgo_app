import 'package:googleapis/slides/v1.dart' as slides;
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:path_provider/path_provider.dart';
import 'google_drive_service.dart';
import 'qr_code_service.dart';
import 'auth_service.dart';
import 'dart:typed_data';
import 'dart:io';

  class GoogleSlidesService {
    final GoogleSignIn _googleSignIn = GoogleSignIn(
      scopes: [
        'https://www.googleapis.com/auth/presentations',
        'https://www.googleapis.com/auth/drive',
      ],
    );

  Future<Map<String, dynamic>> generateID({
    required String presentationId,
    required String name,
    required String idNumber,
    required String gradeLevel,
    required String section,
  }) async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw Exception('Google Sign-In failed: User is null');

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null) throw Exception('Google Sign-In failed: Access token is null');

      final slides.SlidesApi slidesApi = slides.SlidesApi(
        AuthService.createClient(googleAuth.accessToken!),
      );

      final drive.DriveApi driveApi = drive.DriveApi(
        AuthService.createClient(googleAuth.accessToken!),
      );

      final duplicatedFile = drive.File()..name = 'Student ID - $name';
      final duplicatedPresentation = await driveApi.files.copy(duplicatedFile, presentationId);
      final duplicatedPresentationId = duplicatedPresentation.id!;

      final qrData = '$name,$idNumber';
      final qrFile = await QRCodeService.generateQRCodeImage(qrData);

      final GoogleDriveService qrDriveService = GoogleDriveService();
      final qrFileId = await qrDriveService.uploadFile(qrFile, 'qr_code_$idNumber.png');
      if (qrFileId == null) throw Exception('Failed to upload QR code image');

      // QR code image public
      await driveApi.permissions.create(
        drive.Permission()..role = 'reader'..type = 'anyone',
        qrFileId,
      );

      final qrCodeUrl = 'https://drive.google.com/uc?export=view&id=$qrFileId';

      final presentation = await slidesApi.presentations.get(duplicatedPresentationId);
      if (presentation.slides == null || presentation.slides!.isEmpty) {
        throw Exception('No slides found in the presentation');
      }
      final firstSlideId = presentation.slides!.first.objectId;

      // Insert QR Code
      final requests = [
        slides.Request(
          replaceAllText: slides.ReplaceAllTextRequest(
            containsText: slides.SubstringMatchCriteria(text: '{{name}}'),
            replaceText: name,
          ),
        ),
        slides.Request(
          replaceAllText: slides.ReplaceAllTextRequest(
            containsText: slides.SubstringMatchCriteria(text: '{{id}}'),
            replaceText: idNumber,
          ),
        ),
        slides.Request(
          replaceAllText: slides.ReplaceAllTextRequest(
            containsText: slides.SubstringMatchCriteria(text: '{{gradeLevel}}'),
            replaceText: gradeLevel,
          ),
        ),
        slides.Request(
          replaceAllText: slides.ReplaceAllTextRequest(
            containsText: slides.SubstringMatchCriteria(text: '{{section}}'),
            replaceText: section,
          ),
        ),
        slides.Request(
          createImage: slides.CreateImageRequest(
            url: qrCodeUrl,
            elementProperties: slides.PageElementProperties(
              pageObjectId: firstSlideId,
              size: slides.Size(
                height: slides.Dimension(magnitude: 100, unit: 'PT'),
                width: slides.Dimension(magnitude: 100, unit: 'PT'),
              ),
              transform: slides.AffineTransform(
                scaleX: 1,
                scaleY: 1,
                translateX: 90.72,
                translateY: 183.6,
                unit: 'PT',
              ),
            ),
          ),
        ),
      ];

      await slidesApi.presentations.batchUpdate(
        slides.BatchUpdatePresentationRequest(requests: requests),
        duplicatedPresentationId,
      );

      // Export as PDF
      final drive.Media? response = await driveApi.files.export(
        duplicatedPresentationId,
        'application/pdf',
        downloadOptions: drive.DownloadOptions.fullMedia,
      );

      if (response == null) throw Exception('Failed to export presentation: No data received');

      final List<List<int>> chunks = await response.stream.toList();
      final List<int> bytes = chunks.expand((chunk) => chunk).toList();

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/student_id.pdf');
      await file.writeAsBytes(Uint8List.fromList(bytes));

      return {
        'pdfFile': file,
        'qrFileId': qrFileId,
        'duplicatedPresentationId': duplicatedPresentationId,
      };
    } catch (e) {
      rethrow;
    }
  }
}