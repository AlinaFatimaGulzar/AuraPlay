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

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final List<Widget> _screens;
  late AnimationController _fabAnimationController;
  late Animation<double> _fabAnimation;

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

    _fabAnimationController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fabAnimationController, curve: Curves.easeInOut),
    );
    _fabAnimationController.forward();
  }

  @override
  void dispose() {
    _fabAnimationController.dispose();
    super.dispose();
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
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Logout',
          style: TextStyle(
            color: Theme.of(context).textTheme.titleLarge?.color,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(
            color: Theme.of(context).textTheme.bodyMedium?.color,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              'Logout',
              style: TextStyle(color: Colors.white),
            ),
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

    // Restart animation when tab changes
    _fabAnimationController.reset();
    _fabAnimationController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      extendBodyBehindAppBar: _currentIndex == 0,
      appBar: _currentIndex == 0
          ? AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              color: theme.appBarTheme.backgroundColor?.withOpacity(0.8) ??
                  theme.cardColor.withOpacity(0.8),
            ),
          ),
        ),
        leading: GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProfileScreen()),
            );
          },
          child: Container(
            margin: EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  theme.primaryColor,
                  theme.primaryColor.withOpacity(0.7),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.primaryColor.withOpacity(0.3),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.person,
              size: 24,
              color: Colors.white,
            ),
          ),
        ),
        title: Text(
          'AuraPlay',
          style: TextStyle(
            color: theme.textTheme.titleLarge?.color,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: EdgeInsets.only(right: 12, top: 8, bottom: 8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.cardColor.withOpacity(0.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: Icon(
                Icons.logout_rounded,
                size: 22,
                color: theme.textTheme.titleLarge?.color,
              ),
              onPressed: _logout,
            ),
          ),
        ],
      )
          : AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text(
          _getAppBarTitle(),
          style: TextStyle(
            color: theme.textTheme.titleLarge?.color,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: AnimatedSwitcher(
        duration: Duration(milliseconds: 300),
        child: _screens[_currentIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.1),
              blurRadius: 20,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onItemTapped,
          backgroundColor: Colors.transparent,
          selectedItemColor: theme.primaryColor,
          unselectedItemColor: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          selectedFontSize: 12,
          unselectedFontSize: 10,
          items: [
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.home_outlined, Icons.home, 0),
              label: "Home",
            ),
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.favorite_border, Icons.favorite, 1),
              label: "Favorites",
            ),
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.download_outlined, Icons.download, 2),
              label: "Downloads",
            ),
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.people_outline, Icons.people, 3),
              label: "Friends",
            ),
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.chat_bubble_outline, Icons.chat_bubble, 4),
              label: "Chat",
            ),
            BottomNavigationBarItem(
              icon: _buildNavIcon(Icons.group_outlined, Icons.group, 5),
              label: "Party",
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavIcon(IconData outlinedIcon, IconData filledIcon, int index) {
    final isSelected = _currentIndex == index;
    return AnimatedContainer(
      duration: Duration(milliseconds: 200),
      padding: EdgeInsets.all(isSelected ? 8 : 4),
      decoration: BoxDecoration(
        color: isSelected
            ? Theme.of(context).primaryColor.withOpacity(0.15)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        isSelected ? filledIcon : outlinedIcon,
        size: isSelected ? 26 : 24,
      ),
    );
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 1: return 'Favorites';
      case 2: return 'Downloads';
      case 3: return 'Friends';
      case 4: return 'Chat Hub';
      case 5: return 'Watch Party';
      default: return 'AuraPlay';
    }
  }
}

class HomeContent extends StatefulWidget {
  const HomeContent();

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  List<QueryDocumentSnapshot> _searchResults = [];
  bool _isSearching = false;
  late AnimationController _searchAnimationController;
  late Animation<double> _searchAnimation;

  @override
  void initState() {
    super.initState();
    _searchAnimationController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );
    _searchAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _searchAnimationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _searchAnimationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _searchVideo(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      _searchAnimationController.reverse();
      return;
    }

    setState(() => _isSearching = true);
    _searchAnimationController.forward();

    final snapshot = await FirebaseFirestore.instance
        .collection('Videos')
        .where('title', isGreaterThanOrEqualTo: query)
        .where('title', isLessThanOrEqualTo: query + '\uf8ff')
        .get();

    setState(() {
      _searchResults = snapshot.docs;
      _isSearching = false;
    });
  }

  void _playVideo(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final item = MediaItem(
      title: (data['title'] ?? '').toString(),
      thumbnailUrl: (data['thumbnailUrl'] ?? '').toString().isNotEmpty
          ? data['thumbnailUrl'].toString()
          : 'https://via.placeholder.com/150',
      videoUrl: (data['videoUrl'] ?? '').toString().isNotEmpty
          ? data['videoUrl'].toString()
          : '',
      description: (data['description'] ?? '').toString(),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WatchNowScreen(mediaItem: item),
      ),
    );
    _searchController.clear();
    setState(() => _searchResults.clear());
    _searchAnimationController.reverse();
  }

  void _showOptions(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final item = MediaItem(
      title: (data['title'] ?? '').toString(),
      thumbnailUrl: (data['thumbnailUrl'] ?? '').toString().isNotEmpty
          ? data['thumbnailUrl'].toString()
          : 'https://via.placeholder.com/150',
      videoUrl: (data['videoUrl'] ?? '').toString().isNotEmpty
          ? data['videoUrl'].toString()
          : '',
      description: (data['description'] ?? '').toString(),
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                item.title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            _buildBottomSheetOption(
              icon: Icons.favorite_border,
              title: 'Add to Favorites',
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
                    _showSnackBar('Added to Favorites', Icons.favorite, Colors.red);
                  } else {
                    _showSnackBar('Already in Favorites', Icons.info, Colors.orange);
                  }
                }
                Navigator.pop(context);
              },
            ),
            _buildBottomSheetOption(
              icon: Icons.download_outlined,
              title: 'Add to Downloads',
              onTap: () async {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  await FirebaseFirestore.instance
                      .collection('Users')
                      .doc(user.uid)
                      .collection('Downloads')
                      .add({
                    'title': item.title,
                    'thumbnailUrl': item.thumbnailUrl,
                    'downloadUrl': item.videoUrl,
                    'downloadType': 'video',
                    'timestamp': FieldValue.serverTimestamp(),
                  });
                  _showSnackBar('Added to Downloads', Icons.download, Colors.blue);
                } else {
                  _showSnackBar('Please log in first', Icons.error, Colors.red);
                }
                Navigator.pop(context);
              },
            ),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSheetOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: Theme.of(context).primaryColor,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).textTheme.bodyLarge?.color,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }

  void _showSnackBar(String message, IconData icon, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(message, style: TextStyle(color: Colors.white)),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildCategorySection(String label, String category) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: theme.textTheme.titleLarge?.color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SeeAllScreen(category: category, label: label),
                  ),
                );
              },
              icon: Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: theme.primaryColor,
              ),
              label: Text(
                "See All",
                style: TextStyle(
                  color: theme.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('Videos')
              .where('category', isEqualTo: category)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Container(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 4,
                  itemBuilder: (context, index) => _buildShimmerCard(),
                ),
              );
            }
            if (snapshot.hasError) {
              return _buildErrorCard("Error loading $label");
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildErrorCard("No $label found");
            }

            final documents = snapshot.data!.docs;
            return Container(
              height: 220,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: documents.length > 8 ? 8 : documents.length,
                itemBuilder: (context, index) {
                  final doc = documents[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final item = MediaItem(
                    title: (data['title'] ?? '').toString(),
                    thumbnailUrl: (data['thumbnailUrl'] ?? '').toString().isNotEmpty
                        ? data['thumbnailUrl'].toString()
                        : 'https://via.placeholder.com/150',
                    videoUrl: (data['videoUrl'] ?? '').toString().isNotEmpty
                        ? data['videoUrl'].toString()
                        : '',
                    description: (data['description'] ?? '').toString(),
                  );

                  return _buildMediaCard(item, doc, index);
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildMediaCard(MediaItem item, QueryDocumentSnapshot doc, int index) {
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      width: 140,
      margin: EdgeInsets.only(right: 16, left: index == 0 ? 4 : 0),
      child: GestureDetector(
        onTap: () => _playVideo(doc),
        onLongPress: () => _showOptions(doc),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: theme.cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                spreadRadius: 0,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                    child: Container(
                      height: 120,
                      width: double.infinity,
                      child: Image.network(
                        item.thumbnailUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: theme.primaryColor.withOpacity(0.1),
                          child: Icon(
                            Icons.movie,
                            size: 40,
                            color: theme.primaryColor,
                          ),
                        ),
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: theme.cardColor,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: theme.primaryColor,
                                strokeWidth: 2,
                                value: progress.expectedTotalBytes != null
                                    ? progress.cumulativeBytesLoaded /
                                    progress.expectedTotalBytes!
                                    : null,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: theme.textTheme.bodyLarge?.color,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 4),
                      Text(
                        item.description.isNotEmpty
                            ? item.description
                            : 'No description available',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerCard() {
    return Container(
      width: 140,
      margin: EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Theme.of(context).cardColor,
      ),
      child: Column(
        children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              color: Colors.grey[300],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 12,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                SizedBox(height: 8),
                Container(
                  height: 10,
                  width: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Container(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5),
            ),
            SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      color: theme.primaryColor,
      onRefresh: () async {
        setState(() {});
        await Future.delayed(Duration(milliseconds: 500));
      },
      child: SingleChildScrollView(
        padding: EdgeInsets.only(top: 100, left: 16, right: 16),
        physics: AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _searchVideo,
                decoration: InputDecoration(
                  hintText: "Search for movies, songs, cartoons...",
                  filled: true,
                  fillColor: theme.cardColor,
                  prefixIcon: Container(
                    padding: EdgeInsets.all(12),
                    child: Icon(
                      Icons.search,
                      color: theme.primaryColor,
                      size: 22,
                    ),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchResults = [];
                        _isSearching = false;
                      });
                      _searchAnimationController.reverse();
                    },
                  )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  hintStyle: TextStyle(
                    color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                    fontSize: 16,
                  ),
                  contentPadding: EdgeInsets.symmetric(vertical: 16),
                ),
                style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color,
                  fontSize: 16,
                ),
              ),
            ),

            // Search Results
            if (_searchResults.isNotEmpty || _isSearching)
              FadeTransition(
                opacity: _searchAnimation,
                child: Container(
                  margin: EdgeInsets.only(top: 16),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: _isSearching
                      ? Container(
                    padding: EdgeInsets.all(20),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: theme.primaryColor,
                            strokeWidth: 2,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Searching...',
                          style: TextStyle(
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ],
                    ),
                  )
                      : ListView.builder(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    itemCount: _searchResults.length,
                    itemBuilder: (_, index) {
                      final doc = _searchResults[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final title = data['title']?.toString() ?? '';
                      final thumbnailUrl = data['thumbnailUrl']?.toString() ?? '';

                      return ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 50,
                            height: 50,
                            child: Image.network(
                              thumbnailUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: theme.primaryColor.withOpacity(0.1),
                                child: Icon(
                                  Icons.movie,
                                  color: theme.primaryColor,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          title,
                          style: TextStyle(
                            color: theme.textTheme.bodyLarge?.color,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          data['category']?.toString() ?? 'Unknown',
                          style: TextStyle(
                            color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                            fontSize: 12,
                          ),
                        ),
                        trailing: Icon(
                          Icons.play_circle_filled,
                          color: theme.primaryColor,
                          size: 32,
                        ),
                        onTap: () => _playVideo(doc),
                        onLongPress: () => _showOptions(doc),
                      );
                    },
                  ),
                ),
              ),

            // Welcome Section
            if (_searchResults.isEmpty && !_isSearching)
              Container(
                margin: EdgeInsets.symmetric(vertical: 24),
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.primaryColor.withOpacity(0.1),
                      theme.primaryColor.withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: theme.primaryColor.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.primaryColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.waving_hand,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome to AuraPlay!',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.textTheme.titleLarge?.color,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Discover amazing content tailored for you',
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Content Sections
            if (_searchResults.isEmpty && !_isSearching) ...[
              _buildCategorySection("🔥 Trending Movies", "movies"),
              _buildCategorySection("🎵 Popular Songs", "songs"),
              _buildCategorySection("🎨 Cartoons", "cartoons"),
              _buildCategorySection("✨ Other Content", "others"),

              // Quick Actions
              Container(
                margin: EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Actions',
                      style: TextStyle(
                        color: theme.textTheme.titleLarge?.color,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildQuickActionCard(
                            icon: Icons.favorite,
                            title: 'My Favorites',
                            subtitle: 'View saved content',
                            color: Colors.red,
                            onTap: () {
                              // Navigate to favorites - you can implement this
                            },
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _buildQuickActionCard(
                            icon: Icons.download,
                            title: 'Downloads',
                            subtitle: 'Offline content',
                            color: Colors.blue,
                            onTap: () {
                              // Navigate to downloads - you can implement this
                            },
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildQuickActionCard(
                            icon: Icons.people,
                            title: 'Friends',
                            subtitle: 'Connect & share',
                            color: Colors.green,
                            onTap: () {
                              // Navigate to friends - you can implement this
                            },
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _buildQuickActionCard(
                            icon: Icons.group,
                            title: 'Watch Party',
                            subtitle: 'Watch together',
                            color: Colors.purple,
                            onTap: () {
                              // Navigate to watch party - you can implement this
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            // Bottom spacing
            SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: color,
                size: 20,
              ),
            ),
            SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
            SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}