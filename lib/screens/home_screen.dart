// --- Your Imports remain unchanged ---
import 'dart:ui';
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
import 'package:auraplay/screens/chat_hub_screen.dart';
import 'package:auraplay/services/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:auraplay/screens/see_all_screen.dart';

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
      FavoritesScreen(),
      DownloadsScreen(),
      const FriendsScreen(),
      const ChatHubScreen(),
      const WatchPartyOptionsScreen(),
    ];
    _initFCM();
  }

  void _initFCM() async {
    try {
      String? token = await FirebaseMessaging.instance.getToken();
      print("🔑 FCM Token: $token");
    } catch (e) {
      print("❌ Error getting FCM token: $e");
    }
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _auth.signOut();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => LoginScreen()),
      );
    }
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
        leading: GestureDetector(
          onTap: () {
            // ✅ Direct Navigation to Profile (No bottom sheet)
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProfileScreen()),
            );
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.account_circle_outlined,
                  size: 30, color: Colors.black87),
              Text("Profile",
                  style: TextStyle(fontSize: 10, color: Colors.black87)),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, size: 26),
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
          BottomNavigationBarItem(
              icon: Icon(Icons.home, size: 28), label: "Home"),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite, size: 28), label: "Favorites"),
          BottomNavigationBarItem(
              icon: Icon(Icons.file_download, size: 28), label: "Downloads"),
          BottomNavigationBarItem(
              icon: Icon(Icons.people, size: 28), label: "Friends"),
          BottomNavigationBarItem(
              icon: Icon(Icons.chat, size: 28), label: "Chat"),
          BottomNavigationBarItem(
              icon: Icon(Icons.group, size: 28), label: "Watch Party"),
        ],
      ),
    );
  }
}

class HomeContent extends StatefulWidget {
  const HomeContent();

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  final TextEditingController _searchController = TextEditingController();
  List<QueryDocumentSnapshot> _searchResults = [];

  void _searchVideo(String query) async {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('Videos')
        .where('title', isGreaterThanOrEqualTo: query)
        .where('title', isLessThanOrEqualTo: query + '\uf8ff')
        .get();

    setState(() => _searchResults = snapshot.docs);
  }

  void _playVideo(QueryDocumentSnapshot doc) {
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
    _searchController.clear();
    setState(() => _searchResults.clear());
  }

  void _showOptions(QueryDocumentSnapshot doc) {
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

  Widget _buildCategorySection(String label, String category) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: theme.primaryColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SeeAllScreen(category: category, label: label),
                  ),
                );
              },
              child: const Text("See All"),
            ),
          ],
        ),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot>(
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
            return SizedBox(
              height: 190,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: documents.length > 6 ? 6 : documents.length, // limit items shown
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
                    onTap: () => _playVideo(doc),
                    onLongPress: () => _showOptions(doc),
                    child: Container(
                      width: 120,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6,
                            spreadRadius: 1,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(10)),
                            child: Image.network(
                              item.thumbnailUrl,
                              height: 100,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image, size: 60),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding:
                            const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              item.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: _searchVideo,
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
          if (_searchResults.isNotEmpty)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _searchResults.length,
              itemBuilder: (_, index) {
                final doc = _searchResults[index];
                final title =
                    (doc.data() as Map<String, dynamic>)['title'] ?? '';
                return ListTile(
                  title: Text(title),
                  onTap: () => _playVideo(doc),
                  onLongPress: () => _showOptions(doc),
                );
              },
            ),
          _buildCategorySection("Trending Movies", "movies"),
          _buildCategorySection("Songs", "songs"),
          _buildCategorySection("Cartoons", "cartoons"),
          _buildCategorySection("Other", "others"),
        ],
      ),
    );
  }
}
