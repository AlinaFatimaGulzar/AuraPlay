import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:auraplay/providers/theme_provider.dart';
import 'package:auraplay/utils/video_downloader.dart' as downloader;
import 'package:auraplay/screens/offline_video_player.dart';
import 'package:auraplay/screens/home_screen.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';

class DownloadsScreen extends StatefulWidget {
  @override
  _DownloadsScreenState createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  Map<String, double> _downloadProgress = {};
  Set<String> _downloadedTitles = {};

  @override
  void initState() {
    super.initState();
    _checkDownloadedFiles();
  }

  Future<void> _checkDownloadedFiles() async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final files = dir.listSync();
    setState(() {
      _downloadedTitles = files
          .where((f) => f.path.endsWith(".mp4"))
          .map((f) =>
          f.uri.pathSegments.last.replaceAll('.mp4', '').replaceAll('_', ''))
          .toSet();
    });
  }

  Future<void> _removeFromDownloads(String docId) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore
          .collection('Users')
          .doc(user.uid)
          .collection('Downloads')
          .doc(docId)
          .delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Removed from Downloads')),
      );
      _checkDownloadedFiles();
    }
  }

  Future<void> _downloadAndPlayVideo(Map<String, dynamic> data) async {
    final title = data['title'];
    if (title == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Missing title')));
      return;
    }

    try {
      final videoDoc = await _firestore
          .collection('Videos')
          .where('title', isEqualTo: title)
          .limit(1)
          .get();

      if (videoDoc.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Video not found in Videos collection')),
        );
        return;
      }

      final docData = videoDoc.docs.first.data();
      final downloadUrl = docData['videoUrl'];
      final category = docData['category'];

      setState(() {
        _downloadProgress[title] = 0.0;
      });

      String? filePath;

      if (category == 'songs') {
        filePath = await downloader.downloadVideo(
          downloadUrl,
          title.replaceAll(' ', '_'),
          onProgress: (progress) {
            setState(() {
              _downloadProgress[title] = progress;
            });
          },
        );
      } else if (category == 'movies' || category == 'cartoons') {
        filePath = await _downloadFromPixeldrain(downloadUrl, title);
      }

      setState(() {
        _downloadProgress.remove(title);
      });
      _checkDownloadedFiles();

      if (filePath != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OfflineVideoPlayer(filePath: filePath!),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download failed')),
        );
      }
    } catch (e) {
      setState(() {
        _downloadProgress.remove(title);
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  Future<String?> _downloadFromPixeldrain(String pixelDrainUrl, String title) async {
    try {
      final dio = Dio();
      final fileId = pixelDrainUrl.split("/").last;
      final directUrl = "https://pixeldrain.com/api/file/$fileId/download";

      final dir = await getApplicationDocumentsDirectory();
      final savePath = "${dir.path}/${title.replaceAll(' ', '_')}.mp4";

      await dio.download(
        directUrl,
        savePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            setState(() {
              _downloadProgress[title] = received / total;
            });
          }
        },
      );

      return savePath;
    } catch (e) {
      print("PixelDrain download failed: $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final currentTheme = themeProvider.selectedTheme;

    Color cardColor = Colors.white;
    Color textColor = Colors.black;
    BoxDecoration backgroundDecoration;
    bool useGlassEffect = false;

    switch (currentTheme) {
      case 'gradient':
        backgroundDecoration = BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple.shade300, Colors.deepPurple.shade900],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        );
        textColor = Colors.white;
        break;
      case 'glass':
        backgroundDecoration = BoxDecoration(
          color: Colors.white.withOpacity(0.2),
        );
        useGlassEffect = true;
        cardColor = Colors.white.withOpacity(0.1);
        textColor = Colors.white;
        break;
      case 'neon':
        backgroundDecoration = BoxDecoration(color: Colors.black);
        cardColor = Colors.grey.shade900;
        textColor = Colors.cyanAccent;
        break;
      default:
        backgroundDecoration = BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
        );
        break;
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
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => HomeScreen()),
                  (route) => false,
            );
          },
        ),
        backgroundColor: currentTheme == 'glass'
            ? Colors.black.withOpacity(0.5)
            : backgroundDecoration.color ?? Colors.transparent,
        elevation: 0,
        title: Text(
          'Your Downloads',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        centerTitle: true,
      ),
      body: Container(
        decoration: backgroundDecoration,
        child: StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection('Users')
              .doc(user.uid)
              .collection('Downloads')
              .snapshots(),
          builder: (context, snapshot) {
            final downloads = snapshot.data?.docs ?? [];

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: downloads.length,
              itemBuilder: (context, index) {
                final doc = downloads[index];
                final data = doc.data() as Map<String, dynamic>;
                final title = data['title'] ?? '';
                Widget trailingWidget;

                if (_downloadedTitles.contains(title)) {
                  trailingWidget = IconButton(
                    icon: const Icon(Icons.play_arrow, color: Colors.blue),
                    onPressed: () async {
                      final dir = await getApplicationDocumentsDirectory();
                      final path = '${dir.path}/${title.replaceAll(' ', '_')}.mp4';
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OfflineVideoPlayer(filePath: path),
                        ),
                      );
                    },
                  );
                } else if (_downloadProgress.containsKey(title)) {
                  final progress = _downloadProgress[title] ?? 0;
                  trailingWidget = SizedBox(
                    width: 50,
                    height: 50,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(value: progress),
                        Center(
                          child: Text("${(progress * 100).toInt()}%",
                              style: const TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  );
                } else {
                  trailingWidget = IconButton(
                    icon: const Icon(Icons.download_rounded,
                        color: Colors.green),
                    onPressed: () => _downloadAndPlayVideo(data),
                  );
                }

                Widget card = Card(
                  color: cardColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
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
                    trailing: Wrap(
                      spacing: 6,
                      children: [
                        trailingWidget,
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _removeFromDownloads(doc.id),
                        ),
                      ],
                    ),
                  ),
                );

                return useGlassEffect
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: card,
                  ),
                )
                    : card;
              },
            );
          },
        ),
      ),
    );
  }
}
