import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:auraplay/screens/offline_video_player.dart';

class OfflineDownloadsScreen extends StatefulWidget {
  @override
  _OfflineDownloadsScreenState createState() => _OfflineDownloadsScreenState();
}

class _OfflineDownloadsScreenState extends State<OfflineDownloadsScreen> {
  List<FileSystemEntity> _videos = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDownloadedVideos();
  }

  Future<void> _loadDownloadedVideos() async {
    setState(() => _loading = true);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final files = dir.listSync().where((f) => f.path.endsWith('.mp4')).toList();
      setState(() {
        _videos = files;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading videos: ${e.toString()}')),
      );
    }
  }

  Future<void> _deleteVideo(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
        _loadDownloadedVideos();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Video deleted.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting video: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Offline Videos"),
        backgroundColor: Colors.deepPurple,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _videos.isEmpty
          ? const Center(
        child: Text("No offline videos found.",
            style: TextStyle(fontSize: 16)),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _videos.length,
        itemBuilder: (context, index) {
          final file = _videos[index] as File;
          final name = file.path
              .split('/')
              .last
              .replaceAll('.mp4', '')
              .replaceAll('_', ' ');

          return Card(
            color: Colors.grey[200],
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            child: ListTile(
              leading: const Icon(Icons.video_library,
                  color: Colors.deepPurple),
              title: Text(name,
                  style:
                  const TextStyle(fontWeight: FontWeight.bold)),
              trailing: Wrap(
                spacing: 8,
                children: [
                  IconButton(
                    icon: const Icon(Icons.play_arrow,
                        color: Colors.green),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              OfflineVideoPlayer(filePath: file.path),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteVideo(file),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
 