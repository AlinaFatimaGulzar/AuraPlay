import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'chat_screen.dart';

class FriendListScreen extends StatefulWidget {
  const FriendListScreen({super.key});

  @override
  State<FriendListScreen> createState() => _FriendListScreenState();
}

class _FriendListScreenState extends State<FriendListScreen> {
  final currentUid = FirebaseAuth.instance.currentUser!.uid;

  late Future<List<String>> friendsFuture; // ✅ Store future to avoid rebuild fetch

  @override
  void initState() {
    super.initState();
    friendsFuture = fetchFriends(); // ✅ Fetch once here
  }

  Future<List<String>> fetchFriends() async {
    final userDoc =
    await FirebaseFirestore.instance.collection('users').doc(currentUid).get();
    final data = userDoc.data() as Map<String, dynamic>?;

    return List<String>.from(data?['friends'] ?? []);
  }

  Future<void> removeFriend(String friendUid) async {
    final userRef = FirebaseFirestore.instance.collection('users').doc(currentUid);

    await userRef.update({
      'friends': FieldValue.arrayRemove([friendUid]),
    });

    setState(() {
      friendsFuture = fetchFriends(); // ✅ Refresh only when needed
    });
  }

  void showUnfriendDialog(BuildContext context, String friendUid, String friendName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Wrap(
          children: [
            Center(
              child: Container(
                width: 50,
                height: 5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person_remove, color: Colors.red),
              title: Text('Unfriend $friendName'),
              onTap: () async {
                Navigator.pop(context);
                await removeFriend(friendUid);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$friendName has been unfriended')),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.cancel),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Friends'),
        backgroundColor: Colors.deepPurple,
        centerTitle: true,
      ),
      body: FutureBuilder<List<String>>(
        future: friendsFuture, // ✅ Using stored future
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final friends = snapshot.data ?? [];

          if (friends.isEmpty) {
            return const Center(
              child: Text('You have no friends yet.', style: TextStyle(fontSize: 16)),
            );
          }

          return ListView.builder(
            itemCount: friends.length,
            itemBuilder: (context, index) {
              final friendUid = friends[index];

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('users').doc(friendUid).get(),
                builder: (context, friendSnap) {
                  if (!friendSnap.hasData || !friendSnap.data!.exists) {
                    return const SizedBox();
                  }

                  final friendData =
                      friendSnap.data!.data() as Map<String, dynamic>? ?? {};
                  final friendName = friendData['name'] ?? 'No Name';
                  final friendEmail = friendData['email'] ?? '';
                  final friendImage = friendData['imageUrl'];
                  final isOnline = friendData['isOnline'] ?? false;

                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: ListTile(
                      contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      leading: CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.deepPurple.shade100,
                        backgroundImage:
                        friendImage != null ? NetworkImage(friendImage) : null,
                        child: friendImage == null
                            ? Text(
                          friendName[0],
                          style: const TextStyle(
                            color: Colors.deepPurple,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        )
                            : null,
                      ),
                      title: Row(
                        children: [
                          Text(friendName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 16)),
                          const SizedBox(width: 8),
                          if (isOnline)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Online',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(friendEmail),
                      trailing: const Icon(Icons.message_rounded, color: Colors.deepPurple),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              friendId: friendUid,
                              friendName: friendName,
                            ),
                          ),
                        );
                      },
                      onLongPress: () {
                        showUnfriendDialog(context, friendUid, friendName);
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
