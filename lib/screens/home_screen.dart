// ignore_for_file: use_key_in_widget_constructors

import 'dart:ui'; // Added for ImageFilter
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:auraplay/screens/models/media_item.dart';
import 'package:auraplay/screens/login_screen.dart';
import 'package:auraplay/screens/watch_now_screen.dart';
import 'package:auraplay/screens/favorites_screen.dart';
import 'package:auraplay/screens/downloads.dart';
import 'package:auraplay/screens/profile_screen.dart';
import 'package:auraplay/screens/party_lobby_screen.dart';
import 'package:auraplay/screens/WatchPartyOptionsScreen.dart';
import 'package:auraplay/screens/friends_screen.dart';
import 'package:auraplay/screens/chat_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const HomeContent(),
      const FavoritesScreen(),
      DownloadsScreen(),
      const FriendsScreen(),
      ChatScreen(
        friendId: 'some_user_id',
        friendName: 'Friend Name',
      ),
      ProfileScreen(),
      const WatchPartyOptionsScreen(),
    ];
  }

  Future<void> _logout() async {
    await _auth.signOut();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: _currentIndex == 0
          ? AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            const CircleAvatar(
                backgroundImage: AssetImage("assets/profile.jpg")),
            const SizedBox(width: 10),
            Text(
              "Welcome",
              style:
              TextStyle(color: theme.primaryColor, fontSize: 18),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: theme.primaryColor),
            onPressed: _logout,
          ),
          const SizedBox(width: 10),
        ],
      )
          : null,
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onItemTapped,
        backgroundColor: Colors.white,
        selectedItemColor: theme.primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite), label: "Favorites"),
          BottomNavigationBarItem(
              icon: Icon(Icons.file_download), label: "Downloads"),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: "Friends"),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: "Chat"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
          BottomNavigationBarItem(
              icon: Icon(Icons.group), label: "Watch Party"),
        ],
      ),
    );
  }
}

class HomeContent extends StatelessWidget {
  const HomeContent();

  void _showMovieOptions(BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final item = MediaItem(
      title: data['title'] ?? '',
      thumbnailUrl: data['thumbnailUrl'] ?? '',
      videoUrl: data['videoUrl'] ?? '',
      description: data['description'] ?? '',
    );

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (BuildContext bc) {
        return Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.play_arrow),
              title: const Text('Watch Now'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => WatchNowScreen(mediaItem: item),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.favorite_border),
              title: const Text('Add to Favorites'),
              onTap: () async {
                Navigator.pop(context);
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .collection('favorites')
                      .doc(item.title)
                      .set(item.toMap());

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content:
                        Text('${item.title} added to favorites!')),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.download),
              title: const Text('Add to Downloads'),
              onTap: () async {
                Navigator.pop(context);
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  // Save video ID instead of title as document ID
                  await FirebaseFirestore.instance
                      .collection('Users')
                      .doc(user.uid)
                      .collection('Downloads')
                      .doc(doc.id)  // Use video document ID
                      .set({
                    'videoId': doc.id,  // Save video ID for download reference
                    'title': item.title,
                    'thumbnailUrl': item.thumbnailUrl,
                    'description': item.description,
                    'downloadUrl': data['downloadUrl'] ?? '',  // Use downloadUrl from Videos collection
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content:
                        Text('${item.title} added to downloads!')),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: "Find Your Movies",
              filled: true,
              fillColor: Colors.white,
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "Trending Now",
            style: TextStyle(
              color: theme.primaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('Videos').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: theme.primaryColor),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text("Error loading movies",
                      style: TextStyle(color: theme.primaryColor)),
                );
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Text("No movies found",
                      style: TextStyle(color: theme.primaryColor)),
                );
              }

              List<QueryDocumentSnapshot> documents = snapshot.data!.docs;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: documents.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.68,
                ),
                itemBuilder: (context, index) {
                  final doc = documents[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final item = MediaItem(
                    title: data['title'] ?? '',
                    thumbnailUrl: data['thumbnailUrl'] ?? '',
                    videoUrl: data['videoUrl'] ?? '',
                    description: data['description'] ?? '',
                  );

                  return GestureDetector(
                    onLongPress: () => _showMovieOptions(context, doc),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.shade300,
                            blurRadius: 10,
                            spreadRadius: 2,
                            offset: const Offset(2, 4),
                          )
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(15)),
                            child: Image.network(
                              item.thumbnailUrl,
                              height: 140,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(Icons.broken_image,
                                    size: 100, color: Colors.grey);
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              item.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}