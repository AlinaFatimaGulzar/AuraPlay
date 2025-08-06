import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:auraplay/screens/watch_now_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:auraplay/screens/models/media_item.dart';

class SeeAllScreen extends StatelessWidget {
  final String category;
  final String label;

  const SeeAllScreen({Key? key, required this.category, required this.label})
      : super(key: key);

  void _playVideo(BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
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

  void _showOptions(BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final item = MediaItem(
      title: data['title'] ?? '',
      thumbnailUrl: data['thumbnailUrl'] ?? '',
      videoUrl: data['videoUrl'] ?? '',
      description: data['description'] ?? '',
    );

    showModalBottomSheet(
      context: context,
      builder: (_) => Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: const Text('Add to Favorites'),
            onTap: () async {
              final user = FirebaseAuth.instance.currentUser;
              if (user != null) {
                final favRef = FirebaseFirestore.instance
                    .collection('Users')
                    .doc(user.uid)
                    .collection('Favorites');

                final existing = await favRef
                    .where('title', isEqualTo: item.title)
                    .limit(1)
                    .get();

                if (existing.docs.isEmpty) {
                  await favRef.add(item.toMap());
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added to Favorites')),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Already in Favorites')),
                  );
                }
              }
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Add to Downloads'),
            onTap: () async {
              final user = FirebaseAuth.instance.currentUser;
              if (user != null) {
                await FirebaseFirestore.instance
                    .collection('Users')
                    .doc(user.uid)
                    .collection('Downloads')
                    .add(item.toMap());
              }
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text("All $label"),
        backgroundColor: theme.primaryColor,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('Videos')
            .where('category', isEqualTo: category)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
                child: CircularProgressIndicator(color: theme.primaryColor));
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error loading $label"));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text("No $label found"));
          }

          final documents = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: documents.length,
            itemBuilder: (_, index) {
              final doc = documents[index];
              final data = doc.data() as Map<String, dynamic>;
              final title = data['title'] ?? '';
              final thumbnail = data['thumbnailUrl'] ?? '';

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: Image.network(
                    thumbnail,
                    width: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                    const Icon(Icons.broken_image),
                  ),
                  title: Text(title),
                  onTap: () => _playVideo(context, doc),
                  onLongPress: () => _showOptions(context, doc),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
