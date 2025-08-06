import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'chat_screen.dart'; // Import your ChatScreen file

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({Key? key}) : super(key: key);

  @override
  _FriendsScreenState createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  List<Map<String, dynamic>> friendsData = [];
  List<Map<String, dynamic>> filteredFriends = [];
  bool isLoading = true;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    fetchFriends();
  }

  Future<void> fetchFriends() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => isLoading = false);
      return;
    }

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    if (!userDoc.exists || userDoc.data() == null) {
      setState(() => isLoading = false);
      return;
    }

    final List<dynamic>? friendsList = userDoc.data()!['friends'];

    if (friendsList == null || friendsList.isEmpty) {
      setState(() => isLoading = false);
      return;
    }

    List<Map<String, dynamic>> loadedFriends = [];

    for (String friendUid in friendsList) {
      final friendDoc = await FirebaseFirestore.instance.collection('users').doc(friendUid).get();
      if (friendDoc.exists && friendDoc.data() != null) {
        final friendData = friendDoc.data()!;
        loadedFriends.add({
          'uid': friendUid,
          'name': friendData['name'] ?? 'Unknown',
          'email': friendData['email'] ?? '',
          'profilePic': friendData['profilePic'] ?? '',
        });
      }
    }

    setState(() {
      friendsData = loadedFriends;
      filteredFriends = loadedFriends;
      isLoading = false;
    });
  }

  void _searchFriends(String query) {
    final results = friendsData.where((friend) {
      final name = (friend['name'] ?? '').toLowerCase();
      return name.contains(query.toLowerCase());
    }).toList();

    setState(() {
      searchQuery = query;
      filteredFriends = results;
    });
  }

  void _navigateToChatIfFriend(Map<String, dynamic> friend) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final currentUserDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();

    final currentUserData = currentUserDoc.data();
    if (currentUserData == null) return;

    final List<dynamic>? friendsList = currentUserData['friends'];

    if (friendsList != null && friendsList.contains(friend['uid'])) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            friendId: friend['uid'],
            friendName: friend['name'],
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${friend['name']} is not your friend yet.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FD),
      appBar: AppBar(
        elevation: 4,
        backgroundColor: Colors.deepPurpleAccent,
        title: const Text(
          "My Friends",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: _searchFriends,
              decoration: InputDecoration(
                hintText: "Search friends by name...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => _searchFriends(''),
                )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: filteredFriends.isEmpty
                ? const Center(child: Text("No friends found."))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: filteredFriends.length,
              itemBuilder: (context, index) {
                final friend = filteredFriends[index];
                final name = friend['name'] ?? 'Unknown';
                final email = friend['email'] ?? 'No email';

                return Card(
                  elevation: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.deepPurple[200],
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      email,
                      style: const TextStyle(fontSize: 14),
                    ),
                    onTap: () => _navigateToChatIfFriend(friend),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
