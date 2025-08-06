import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class PixeldrainDownloadsScreen extends StatefulWidget {
  const PixeldrainDownloadsScreen({Key? key}) : super(key: key);

  @override
  State<PixeldrainDownloadsScreen> createState() =>
      _PixeldrainDownloadsScreenState();
}

class _PixeldrainDownloadsScreenState
    extends State<PixeldrainDownloadsScreen> {
  final Map<String, double> _downloadProgress = {};

  /// Extracts file ID from PixelDrain link
  String extractVideoId(String url) {
    try {
      Uri uri = Uri.parse(url);
      return uri.pathSegments.last;
    } catch (e) {
      debugPrint("Invalid URL: $e");
      return '';
    }
  }

  /// Downloads file using Dio from PixelDrain
  Future<String?> _downloadPixeldrainVideo(String videoId, String title) async {
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Storage permission is required.")),
      );
      return null;
    }

    try {
      final dio = Dio();
      final dir = await getExternalStorageDirectory();
      final path = dir?.path ?? "/storage/emulated/0/Download";
      final sanitizedTitle = title.replaceAll(RegExp(r'[^\w\s]+'), '_');
      final filePath = "$path/$sanitizedTitle.mp4";

      final url = "https://pixeldrain.com/api/file/$videoId/download";

      await dio.download(
        url,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            setState(() {
              _downloadProgress[title] = received / total;
            });
          }
        },
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
          validateStatus: (status) => status! < 500,
        ),
      );

      return filePath;
    } catch (e) {
      debugPrint("Download failed: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Download failed for $title")),
      );
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("PixelDrain Downloads")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('videos')
            .where('category', whereIn: ['movies', 'songs'])
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Something went wrong.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No videos available.'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final title = data['title'] ?? 'Untitled';
              final url = data['videoUrl'] ?? '';
              final id = extractVideoId(url);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text(title),
                  subtitle: _downloadProgress.containsKey(title)
                      ? LinearProgressIndicator(value: _downloadProgress[title])
                      : Text("Ready to download"),
                  trailing: IconButton(
                    icon: const Icon(Icons.download),
                    onPressed: id.isEmpty
                        ? null
                        : () async {
                      final filePath =
                      await _downloadPixeldrainVideo(id, title);
                      if (filePath != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Downloaded: $title")),
                        );
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
