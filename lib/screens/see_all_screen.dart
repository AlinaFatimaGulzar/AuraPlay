import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:auraplay/screens/watch_now_screen.dart';
import 'package:auraplay/screens/models/media_item.dart';
import 'package:auraplay/screens/downloads.dart';
import 'favorites_screen.dart';

class SeeAllScreen extends StatefulWidget {
  final String category;
  final String label;

  const SeeAllScreen({Key? key, required this.category, required this.label}) : super(key: key);

  @override
  _SeeAllScreenState createState() => _SeeAllScreenState();
}

class _SeeAllScreenState extends State<SeeAllScreen> {
  String _searchQuery = '';
  final userId = FirebaseAuth.instance.currentUser?.uid;

  Set<String> addedToDownloads = {};
  Set<String> addedToFavorites = {};

  void _playVideo(BuildContext context, Map<String, dynamic> data) {
    final String videoUrl = data['videoUrl'] ?? '';

    if (videoUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Video URL is missing or invalid")),
      );
      return;
    }

    final item = MediaItem(
      title: data['title'] ?? '',
      thumbnailUrl: data['thumbnailUrl'] ?? 'https://via.placeholder.com/150',
      videoUrl: videoUrl,
      description: data['description'] ?? '',
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WatchNowScreen(mediaItem: item)),
    );
  }


  Future<void> _addToCollection(String type, Map<String, dynamic> data) async {
    if (userId == null) return;

    final collectionName = type == "downloads" ? "Downloads" : "Favorites";

    final docRef = FirebaseFirestore.instance
        .collection("Users")
        .doc(userId)
        .collection(collectionName)
        .doc(data['videoUrl']); // unique doc id by videoUrl

    await docRef.set({
      'title': data['title'],
      'thumbnailUrl': data['thumbnailUrl'],
      'videoUrl': data['videoUrl'],
      'description': data['description'],
      'category': data['category'],
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (type == "downloads") {
      setState(() {
        addedToDownloads.add(data['videoUrl']);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${data['title']} added to Downloads")),
      );
    } else {
      setState(() {
        addedToFavorites.add(data['videoUrl']);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${data['title']} added to Favorites")),
      );
    }
  }

  void _showOptions(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              if (!addedToDownloads.contains(data['videoUrl']))
                ListTile(
                  leading: const Icon(Icons.download),
                  title: const Text("Add to Downloads"),
                  onTap: () {
                    Navigator.pop(context);
                    _addToCollection("downloads", data);
                  },
                ),
              if (!addedToFavorites.contains(data['videoUrl']))
                ListTile(
                  leading: const Icon(Icons.favorite_border),
                  title: const Text("Add to Favorites"),
                  onTap: () {
                    Navigator.pop(context);
                    _addToCollection("favorites", data);
                  },
                ),
            ],
          ),
        );
      },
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
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: "Search ${widget.label}...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // List of Items
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Videos')
                  .where('category', isEqualTo: widget.category)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                      child: CircularProgressIndicator(color: theme.primaryColor));
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error loading ${widget.label}"));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("No ${widget.label} found"));
                }

                // Filter by search query
                final documents = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final title = (data['title'] ?? '').toString().toLowerCase();
                  return title.contains(_searchQuery);
                }).toList();

                if (documents.isEmpty) {
                  return Center(child: Text("No results match your search"));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: documents.length,
                  itemBuilder: (_, index) {
                    final doc = documents[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final title = data['title'] ?? '';
                    final thumbnail = data['thumbnailUrl'] ?? '';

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
                            errorBuilder: (_, __, ___) =>
                            const Icon(Icons.broken_image),
                          ),
                        ),
                        title: Text(title),
                        onTap: () => _playVideo(context, data),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!addedToDownloads.contains(data['videoUrl']))
                              IconButton(
                                icon: const Icon(Icons.download_rounded,
                                    color: Colors.green),
                                onPressed: () =>
                                    _addToCollection("downloads", data),
                              ),
                            if (!addedToFavorites.contains(data['videoUrl']))
                              IconButton(
                                icon: const Icon(Icons.favorite_border,
                                    color: Colors.red),
                                onPressed: () =>
                                    _addToCollection("favorites", data),
                              ),
                            IconButton(
                              icon: const Icon(Icons.more_vert),
                              onPressed: () => _showOptions(data),
                            ),
                          ],
                        ),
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
