import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final TextEditingController _searchController = TextEditingController();
  String _searchText = "";

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Find Friends"),
        backgroundColor: Colors.deepPurple,
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchText = value.trim().toLowerCase();
                });
              },
              style: const TextStyle(color: Colors.black), // Ensures text shows while typing
              keyboardType: TextInputType.text, // Helps keep keyboard stable
              textInputAction: TextInputAction.search, // Avoids rebuild glitch
              decoration: InputDecoration(
                hintText: "Search by name...",
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final allUsers = snapshot.data!.docs.where((doc) => doc.id != currentUserId).toList();

          if (allUsers.isEmpty) {
            return const Center(child: Text("No other users found."));
          }

          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots(),
            builder: (context, friendSnapshot) {
              if (!friendSnapshot.hasData || !friendSnapshot.data!.exists) return const SizedBox();

              final currentUserData = friendSnapshot.data!.data() as Map<String, dynamic>? ?? {};
              final friends = List<String>.from(currentUserData['friends'] ?? []);

              final filteredUsers = allUsers.where((user) {
                final userData = user.data() as Map<String, dynamic>;
                final name = userData['name']?.toString().toLowerCase() ?? '';
                return _searchText.isEmpty || name.contains(_searchText);
              }).toList();

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: filteredUsers.length,
                itemBuilder: (context, index) {
                  final user = filteredUsers[index];
                  final uid = user.id;

                  final userData = user.data() as Map<String, dynamic>;
                  final name = userData['name']?.toString() ?? 'No Name';
                  final email = userData['email']?.toString() ?? 'No Email';

                  final requestId = '${currentUserId}_$uid';
                  final isFriend = friends.contains(uid);

                  return StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance.collection('friend_requests').doc(requestId).snapshots(),
                    builder: (context, requestSnapshot) {
                      final alreadyRequested = requestSnapshot.hasData &&
                          requestSnapshot.data!.exists &&
                          requestSnapshot.data!.get('status') == 'pending';

                      return Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        color: Colors.grey.shade100,
                        elevation: 4,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.deepPurple,
                            child: Icon(Icons.person, color: Colors.white),
                          ),
                          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(email),
                          trailing: isFriend
                              ? const Text("Friend", style: TextStyle(color: Colors.green))
                              : alreadyRequested
                              ? ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _cancelFriendRequest(requestId, uid),
                            child: const Text("Delete Request"),
                          )
                              : ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _sendFriendRequest(uid),
                            child: const Text("Send Request"),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _sendFriendRequest(String receiverUid) async {
    final requestId = "$currentUserId\_$receiverUid";
    final requestRef = FirebaseFirestore.instance.collection('friend_requests').doc(requestId);

    final existingRequest = await requestRef.get();
    if (existingRequest.exists) return;

    await requestRef.set({
      'from': currentUserId,
      'to': receiverUid,
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance.collection('users').doc(currentUserId).update({
      'friendRequests': FieldValue.arrayUnion([requestId])
    });

    await FirebaseFirestore.instance.collection('users').doc(receiverUid).update({
      'friendRequests': FieldValue.arrayUnion([requestId])
    });
  }

  Future<void> _cancelFriendRequest(String requestId, String receiverUid) async {
    final requestRef = FirebaseFirestore.instance.collection('friend_requests').doc(requestId);
    await requestRef.delete();

    await FirebaseFirestore.instance.collection('users').doc(currentUserId).update({
      'friendRequests': FieldValue.arrayRemove([requestId])
    });

    await FirebaseFirestore.instance.collection('users').doc(receiverUid).update({
      'friendRequests': FieldValue.arrayRemove([requestId])
    });
  }
}
