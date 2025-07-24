import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class UserListScreen extends StatelessWidget {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Find Friends"),
        backgroundColor: Colors.deepPurple,
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final users = snapshot.data!.docs.where((doc) => doc.id != currentUserId).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final uid = user.id;
              final name = user['name'] ?? 'No Name';

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('friend_requests').doc('${currentUserId}_$uid').get(),
                builder: (context, requestSnapshot) {
                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('users').doc(currentUserId).get(),
                    builder: (context, friendSnapshot) {
                      if (!friendSnapshot.hasData || !friendSnapshot.data!.exists) return const SizedBox();

                      final currentUserData = friendSnapshot.data!.data() as Map<String, dynamic>;
                      final friends = List<String>.from(currentUserData['friends'] ?? []);

                      final isFriend = friends.contains(uid);
                      final alreadyRequested = requestSnapshot.data?.exists == true &&
                          requestSnapshot.data!['status'] == 'pending';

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
                          trailing: isFriend
                              ? const Text("Friend", style: TextStyle(color: Colors.green))
                              : alreadyRequested
                              ? const Text("Requested", style: TextStyle(color: Colors.orange))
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
    final requestId = "${currentUserId}_$receiverUid";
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
}
