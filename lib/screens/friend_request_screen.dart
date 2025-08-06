import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class FriendRequestsScreen extends StatelessWidget {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Friend Requests"),
        backgroundColor: Colors.deepPurple,
        centerTitle: true,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('friend_requests')
            .where('to', isEqualTo: currentUserId)
            .where('status', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final requests = snapshot.data!.docs;

          if (requests.isEmpty) {
            return const Center(
              child: Text(
                "No pending requests",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              final fromUid = request['from'];
              final requestId = request.id;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('users').doc(fromUid).get(),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                    return const SizedBox.shrink();
                  }

                  final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                  final name = userData['name'] ?? 'Unknown';
                  final email = userData['email'] ?? 'Someone';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7F00FF), Color(0xFFE100FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      leading: CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white,
                        child: const Icon(Icons.person, size: 28, color: Colors.deepPurple),
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        "$email wants to connect with you",
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check_circle, color: Colors.green, size: 28),
                            onPressed: () => _acceptRequest(requestId, fromUid),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.cancel, color: Colors.redAccent, size: 28),
                            onPressed: () => _rejectRequest(requestId, fromUid),
                          ),
                        ],
                      ),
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

  Future<void> _acceptRequest(String requestId, String senderUid) async {
    final batch = FirebaseFirestore.instance.batch();

    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(currentUserId);
    final senderRef = FirebaseFirestore.instance.collection('users').doc(senderUid);
    final requestRef = FirebaseFirestore.instance.collection('friend_requests').doc(requestId);

    batch.update(currentUserRef, {
      'friends': FieldValue.arrayUnion([senderUid]),
      'friendRequests': FieldValue.arrayRemove([requestId]),
    });

    batch.update(senderRef, {
      'friends': FieldValue.arrayUnion([currentUserId]),
      'friendRequests': FieldValue.arrayRemove([requestId]),
    });

    batch.update(requestRef, {'status': 'accepted'});
    await batch.commit();
  }

  Future<void> _rejectRequest(String requestId, String senderUid) async {
    final batch = FirebaseFirestore.instance.batch();

    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(currentUserId);
    final senderRef = FirebaseFirestore.instance.collection('users').doc(senderUid);
    final requestRef = FirebaseFirestore.instance.collection('friend_requests').doc(requestId);

    batch.update(currentUserRef, {
      'friendRequests': FieldValue.arrayRemove([requestId]),
    });

    batch.update(senderRef, {
      'friendRequests': FieldValue.arrayRemove([requestId]),
    });

    batch.update(requestRef, {'status': 'rejected'});
    await batch.commit();
  }
}
