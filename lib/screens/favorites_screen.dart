import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/media_item.dart';
import 'watch_now_screen.dart';
import '../providers/theme_provider.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({Key? key}) : super(key: key);

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final user = FirebaseAuth.instance.currentUser;

  late Future<List<Map<String, dynamic>>> _favoritesFuture;

  @override
  void initState() {
    super.initState();
    _favoritesFuture = fetchFavorites();
  }

  Future<List<Map<String, dynamic>>> fetchFavorites() async {
    if (user == null) return [];

    final snapshot = await FirebaseFirestore.instance
        .collection('Users')
        .doc(user!.uid)
        .collection('Favorites')
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return {
        'id': doc.id,
        'title': (data['title'] ?? '').toString(),
        'thumbnailUrl': (data['thumbnailUrl'] ?? '').toString(),
        'videoUrl': (data['videoUrl'] ?? '').toString(),
        'description': (data['description'] ?? '').toString(),
      };
    }).toList();
  }

  Future<void> deleteFavorite(String id) async {
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('Users')
          .doc(user!.uid)
          .collection('Favorites')
          .doc(id)
          .delete();
    }
  }

  Future<void> _refreshFavorites() async {
    setState(() {
      _favoritesFuture = fetchFavorites();
    });
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Favorite'),
        content: Text('Are you sure you want to delete this item?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              await deleteFavorite(id);
              Navigator.pop(context);
              await _refreshFavorites();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Favorite deleted')),
              );
            },
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final selectedTheme = themeProvider.selectedTheme;

    BoxDecoration? backgroundDecoration;
    Color cardColor = Colors.white;
    Color textColor = Colors.black;
    Color titleColor = Colors.deepPurple;

    if (selectedTheme == 'purple') {
      backgroundDecoration = BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepPurple.shade300, Colors.deepPurple.shade900],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      );
      textColor = Colors.white;
    } else {
      backgroundDecoration = BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
      );
      cardColor = Theme.of(context).cardColor;
      textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;
    }

    return Scaffold(
      body: Container(
        decoration: backgroundDecoration,
        child: SafeArea(
          child: Column(
            children: [
              AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                title: Text(
                  'Your Favorites',
                  style: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 20),
                ),
                centerTitle: true,
                iconTheme: IconThemeData(color: textColor),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshFavorites,
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('Users')
                        .doc(user?.uid)
                        .collection('Favorites')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator(color: Colors.deepPurple));
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Text(
                            "No Favorites Yet!",
                            style: TextStyle(fontSize: 18, color: textColor.withOpacity(0.7), fontWeight: FontWeight.w500),
                          ),
                        );
                      }

                      final favorites = snapshot.data!.docs.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        return {
                          'id': doc.id,
                          'title': (data['title'] ?? '').toString(),
                          'thumbnailUrl': (data['thumbnailUrl'] ?? '').toString(),
                          'videoUrl': (data['videoUrl'] ?? '').toString(),
                          'description': (data['description'] ?? '').toString(),
                        };
                      }).toList();

                      return GridView.builder(
                        padding: EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 0.65,
                        ),
                        itemCount: favorites.length,
                        itemBuilder: (context, index) {
                          final item = favorites[index];

                          final content = Container(
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                                  child: Image.network(
                                    (item['thumbnailUrl'] ?? '').toString(),
                                    height: 140,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      height: 140,
                                      color: Colors.grey.shade300,
                                      child: Icon(Icons.broken_image, color: Colors.grey, size: 40),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    (item['title'] ?? '').toString(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textColor,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                Spacer(),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: Text(
                                    "Tap to Watch\nLong Press to Delete",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: titleColor,
                                      height: 1.4,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          );

                          return GestureDetector(
                            onTap: () {
                              final mediaItem = MediaItem(
                                title: (item['title'] ?? '').toString(),
                                thumbnailUrl: (item['thumbnailUrl'] ?? '').toString(),
                                videoUrl: (item['videoUrl'] ?? '').toString(),
                                description: (item['description'] ?? '').toString(),
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => WatchNowScreen(mediaItem: mediaItem),
                                ),
                              );
                            },
                            onLongPress: () {
                              _confirmDelete(context, item['id'].toString());
                            },
                            child: content,
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
