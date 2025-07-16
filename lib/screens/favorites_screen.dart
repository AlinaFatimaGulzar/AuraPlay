import 'dart:ui';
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
        .collection('users')
        .doc(user!.uid)
        .collection('favorites')
        .get();

    return snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        'title': doc['title'],
        'thumbnailUrl': doc['thumbnailUrl'],
        'videoUrl': doc['videoUrl'],
        'description': doc['description'],
      };
    }).toList();
  }

  Future<void> deleteFavorite(String id) async {
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .collection('favorites')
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

    // Theme-based styling
    BoxDecoration? backgroundDecoration;
    bool useGlass = false;
    Color cardColor = Colors.white;
    Color textColor = Colors.black;
    Color titleColor = Colors.deepPurple;

    switch (selectedTheme) {
      case 'gradient':
        backgroundDecoration = BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple.shade300, Colors.deepPurple.shade900],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        );
        textColor = Colors.white;
        break;

      case 'glass':
        backgroundDecoration = BoxDecoration(
          color: Colors.white.withOpacity(0.2),
        );
        useGlass = true;
        cardColor = Colors.white.withOpacity(0.1);
        textColor = Colors.white;
        break;

      case 'neon':
        backgroundDecoration = BoxDecoration(color: Colors.black);
        cardColor = Colors.grey.shade900;
        textColor = Colors.cyanAccent;
        titleColor = Colors.cyanAccent;
        break;

      default:
        backgroundDecoration = BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor);
        cardColor = Theme.of(context).cardColor;
        textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;
        break;
    }

    return Scaffold(
      body: Container(
        decoration: backgroundDecoration,
        child: SafeArea(
          child: Column(
            children: [
              AppBar(
                backgroundColor: selectedTheme == 'glass' ? Colors.black.withOpacity(0.5) : Colors.transparent,
                elevation: 0,
                title: Text(
                  'Your Favorites',
                  style: TextStyle(color: textColor),
                ),
                centerTitle: true,
                iconTheme: IconThemeData(color: textColor),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshFavorites,
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(user?.uid)
                        .collection('favorites')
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

                      final favorites = snapshot.data!.docs.map((doc) => {
                        'id': doc.id,
                        'title': doc['title'],
                        'thumbnailUrl': doc['thumbnailUrl'],
                        'videoUrl': doc['videoUrl'],
                        'description': doc['description'],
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
                                  color: Colors.grey.withOpacity(0.3),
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
                                    item['thumbnailUrl'],
                                    height: 140,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    item['title'],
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
                                title: item['title'],
                                thumbnailUrl: item['thumbnailUrl'],
                                videoUrl: item['videoUrl'],
                                description: item['description'],
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => WatchNowScreen(mediaItem: mediaItem),
                                ),
                              );
                            },
                            onLongPress: () {
                              _confirmDelete(context, item['id']);
                            },
                            child: useGlass
                                ? ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                child: content,
                              ),
                            )
                                : content,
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
