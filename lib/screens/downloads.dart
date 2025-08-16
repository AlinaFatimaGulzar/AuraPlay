import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:auraplay/providers/theme_provider.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'offline_video_player.dart';

class DownloadsScreen extends StatefulWidget {
  @override
  _DownloadsScreenState createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final Dio _dio = Dio();

  Map<String, double> _downloadProgress = {};
  Set<String> _downloadedTitles = {};

  @override
  void initState() {
    super.initState();
    _checkDownloadedFiles();
  }

  Future<Directory> _getDownloadDirectory() async {
    if (Platform.isAndroid) {
      final dir = Directory('/storage/emulated/0/Download/AuraPlay');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } else {
      return await getApplicationDocumentsDirectory();
    }
  }

  Future<void> _checkDownloadedFiles() async {
    try {
      final Directory dir = await _getDownloadDirectory();
      final files = dir.listSync();
      setState(() {
        _downloadedTitles = files
            .where((f) => f.path.endsWith(".mp4"))
            .map((f) =>
            f.uri.pathSegments.last.replaceAll(".mp4", "").replaceAll('_', ''))
            .toSet();
      });
    } catch (e) {
      setState(() {
        _downloadedTitles = {};
      });
      print("Error checking downloaded files: $e");
    }
  }

  Future<String?> _downloadVideoFile(
      String url,
      String filename, {
        Function(double progress)? onProgress,
      }) async {
    try {
      filename = filename.replaceAll(RegExp(r'[^\w\s]+'), '_').trim();
      if (!filename.endsWith('.mp4')) filename = '$filename.mp4';

      if (url.contains('drive.google.com') &&
          !url.contains('uc?export=download')) {
        final uri = Uri.parse(url);
        String? fileId;
        if (uri.pathSegments.contains('d')) {
          final idx = uri.pathSegments.indexOf('d');
          if (idx >= 0 && idx + 1 < uri.pathSegments.length) {
            fileId = uri.pathSegments[idx + 1];
          }
        }
        fileId ??= uri.queryParameters['id'];
        if (fileId != null && fileId.isNotEmpty) {
          url = 'https://drive.google.com/uc?export=download&id=$fileId';
        }
      }

      final Directory dir = await _getDownloadDirectory();
      final String savePath = '${dir.path}/$filename';
      final File file = File(savePath);

      final response = await _dio.download(
        url,
        savePath,
        options: Options(
          headers: {"User-Agent": "Mozilla/5.0"},
          responseType: ResponseType.bytes,
          followRedirects: true,
          validateStatus: (status) => status != null && status < 500,
        ),
        onReceiveProgress: (int received, int total) {
          if (total != -1 && onProgress != null) {
            double progress = received / total;
            if (progress.isNaN) progress = 0.0;
            if (progress < 0) progress = 0.0;
            if (progress > 1) progress = 1.0;
            onProgress(progress);
          }
        },
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          await file.exists()) {
        return savePath;
      } else {
        if (await file.exists()) await file.delete();
        return null;
      }
    } catch (e) {
      print('Download exception: $e');
      return null;
    }
  }

  Future<void> _downloadVideo(Map<String, dynamic> data) async {
    final title = data['title'];
    if (title == null) return;

    try {
      final videoDoc = await _firestore
          .collection('Videos')
          .where('title', isEqualTo: title)
          .limit(1)
          .get();

      if (videoDoc.docs.isEmpty) return;

      final downloadUrl = videoDoc.docs.first['downloadUrl'] as String?;
      if (downloadUrl == null || downloadUrl.isEmpty) return;

      setState(() {
        _downloadProgress[title] = 0.0;
      });

      final filePath = await _downloadVideoFile(
        downloadUrl,
        title.replaceAll(' ', '_'),
        onProgress: (progress) {
          setState(() {
            _downloadProgress[title] = progress;
          });
        },
      );

      setState(() {
        _downloadProgress.remove(title);
      });

      if (filePath != null) {
        await _checkDownloadedFiles();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download completed')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download failed')),
        );
      }
    } catch (e) {
      setState(() {
        _downloadProgress.remove(data['title']);
      });
    }
  }

  Future<void> _removeFromDownloads(String title, String docId) async {
    // Remove file from local storage
    final Directory dir = await _getDownloadDirectory();
    final String filePath = '${dir.path}/${title.replaceAll(' ', '_')}.mp4';
    final File file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }

    // Remove from Firestore user's downloads list
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore
          .collection('Users')
          .doc(user.uid)
          .collection('Downloads')
          .doc(docId)
          .delete();
    }

    // ✅ No deletion from main Videos collection now

    await _checkDownloadedFiles();

    setState(() {
      _downloadedTitles.remove(title);
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final currentTheme = themeProvider.selectedTheme;

    Color cardColor;
    Color textColor;
    BoxDecoration backgroundDecoration;

    if (currentTheme == 'purple') {
      backgroundDecoration = BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepPurple.shade300, Colors.deepPurple.shade900],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      );
      cardColor = Colors.deepPurple.shade700.withOpacity(0.8);
      textColor = Colors.white;
    } else {
      backgroundDecoration =
          BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor);
      cardColor = Colors.white;
      textColor = Colors.black;
    }

    if (user == null) {
      return Scaffold(
        body: Center(
          child: Text('Please log in to view downloads',
              style: TextStyle(color: textColor)),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title:
        const Text("Your Downloads", style: TextStyle(color: Colors.white)),
      ),
      body: SafeArea(
        child: Container(
          decoration: backgroundDecoration,
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('Users')
                .doc(user.uid)
                .collection('Downloads')
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Text("No downloads yet",
                      style: TextStyle(color: textColor)),
                );
              }

              final downloads = snapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: downloads.length,
                itemBuilder: (context, index) {
                  final doc = downloads[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final title = (data['title'] ?? '') as String;

                  Widget trailingWidget;

                  if (_downloadProgress.containsKey(title)) {
                    final progress = _downloadProgress[title] ?? 0;
                    trailingWidget = SizedBox(
                      width: 48,
                      height: 48,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                              value: progress, strokeWidth: 3),
                          Center(
                            child: Text(
                              "${(progress * 100).toInt()}%",
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                    );
                  } else {
                    trailingWidget = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.download_rounded,
                              color: Colors.green),
                          onPressed: () => _downloadVideo(data),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () =>
                              _removeFromDownloads(title, doc.id),
                        ),
                        if (_downloadedTitles.contains(title))
                          IconButton(
                            icon: const Icon(Icons.play_arrow,
                                color: Colors.blue),
                            onPressed: () async {
                              final dir = await _getDownloadDirectory();
                              final filePath =
                                  '${dir.path}/${title.replaceAll(' ', '_')}.mp4';
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      OfflineVideoPlayer(filePath: filePath),
                                ),
                              );
                            },
                          ),
                      ],
                    );
                  }

                  Widget card = Card(
                    color: cardColor,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          data['thumbnailUrl'] ?? '',
                          height: 60,
                          width: 60,
                          fit: BoxFit.cover,
                        ),
                      ),
                      title: Text(title,
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: textColor)),
                      subtitle: Text(
                        data['description'] ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: textColor.withOpacity(0.8)),
                      ),
                      trailing: trailingWidget,
                    ),
                  );

                  return card;
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
