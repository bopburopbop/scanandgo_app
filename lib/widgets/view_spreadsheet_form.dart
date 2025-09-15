import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/google_drive_service.dart';

class ViewSpreadsheetsScreen extends StatefulWidget {
  const ViewSpreadsheetsScreen({super.key});

  @override
  ViewSpreadsheetsScreenState createState() => ViewSpreadsheetsScreenState();
}

class ViewSpreadsheetsScreenState extends State<ViewSpreadsheetsScreen> {
  List<Map<String, String>> _spreadsheets = [];
  bool _isLoading = true;

  final gradientColors = [
    const Color.fromRGBO(58, 156, 66, 1),
    const Color.fromRGBO(13, 104, 42, 1),
  ];

  Future<void> _loadSpreadsheets() async {
    setState(() => _isLoading = true);
    try {
      final driveService = GoogleDriveService();
      final files = await driveService.getSpreadsheets(refresh: true);
      setState(() {
        _spreadsheets = files;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
       if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete spreadsheet: $e')),
      );
    }
    }
  }

  Future<void> _deleteSpreadsheet(String fileId) async {
    try {
      final driveService = GoogleDriveService();
      await driveService.deleteFile(fileId);
      await _loadSpreadsheets();
    } catch (e) {
       if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete spreadsheet: $e')),
        );
      }
    }
  }

  Future<void> _openSpreadsheet(String fileId) async {
    final Uri url = Uri.parse("https://docs.google.com/spreadsheets/d/$fileId/edit");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to open spreadsheet')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSpreadsheets();
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text(
          'View Spreadsheets',
          style: TextStyle(fontFamily: 'Michroma', fontSize: 18, color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadSpreadsheets,
          ),
        ],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _spreadsheets.isEmpty
              ? const Center(
                  child: Text(
                    "No spreadsheets found",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.grey),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 10, left: 14, right: 14),
                  child: ListView.separated(
                    itemCount: _spreadsheets.length,
                    separatorBuilder: (context, index) => const Divider(color: Colors.grey, height: 1),
                    itemBuilder: (context, index) {
                      final file = _spreadsheets[index];
                      return ListTile(
                        title: Text(
                          file['name']!,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'ID: ${file['id']}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.open_in_new, color: Color.fromRGBO(0, 104, 55, 1)),
                              onPressed: () => _openSpreadsheet(file['id']!),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteSpreadsheet(file['id']!),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
