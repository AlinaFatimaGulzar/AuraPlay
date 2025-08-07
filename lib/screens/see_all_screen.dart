import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:auraplay/screens/watch_now_screen.dart';
import 'package:auraplay/screens/models/media_item.dart';
import 'package:dio/dio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';

class SeeAllScreen extends StatefulWidget {
  final String category;
  final String label;

  const SeeAllScreen({Key? key, required this.category, required this.label})
      : super(key: key);

  @override
  _SeeAllScreenState createState() => _SeeAllScreenState();
}

class _SeeAllScreenState extends State<SeeAllScreen> {
  String _searchQuery = '';

  Future<void> downloadPixeldrainVideo(BuildContext context, String url, String fileName) async {
    final status = await Permission.storage.request();

    if (status.isGranted) {
      final dir = await getExternalStorageDirectory();
      final filePath = "${dir!.path}/$fileName.mp4";

      try {
        final dio = Dio();
        await dio.download(url, filePath);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Download complete")));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Download failed")));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Permission denied")));
    }
  }

  void _playVideo(BuildContext context, Map<String, dynamic> data) {
    final item = MediaItem(
      title: data['title'] ?? '',
      thumbnailUrl: data['thumbnailUrl'] ?? '',
      videoUrl: data['videoUrl'] ?? '',
      description: data['description'] ?? '',
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WatchNowScreen(mediaItem: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text("All ${widget.label}"),
        backgroundColor: theme.primaryColor,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search ${widget.label}...",
                prefixIcon: Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Videos')
                  .where('category', isEqualTo: widget.category)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(color: theme.primaryColor));
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error loading ${widget.label}"));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("No ${widget.label} found"));
                }

                final documents = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final title = (data['title'] ?? '').toString().toLowerCase();
                  return title.contains(_searchQuery);
                }).toList();

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: documents.length,
                  itemBuilder: (_, index) {
                    final doc = documents[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final title = data['title'] ?? '';
                    final thumbnail = data['thumbnailUrl'] ?? '';
                    final downloadType = data['downloadType'] ?? 'drive';
                    final downloadUrl = data['downloadUrl'] ?? '';

                    return Card(
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(10),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            thumbnail,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                          ),
                        ),
                        title: Text(title),
                        subtitle: downloadType == 'pixeldrain'
                            ? TextButton.icon(
                          icon: Icon(Icons.download, color: theme.primaryColor),
                          label: Text("Download", style: TextStyle(color: theme.primaryColor)),
                          onPressed: () async {
                            await downloadPixeldrainVideo(context, downloadUrl, title);
                          },
                        )
                            : null,
                        onTap: () => _playVideo(context, data),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
