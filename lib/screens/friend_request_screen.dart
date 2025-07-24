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
            return const Center(child: Text("No pending requests"));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              final fromUid = request['from'];
              final requestId = request.id;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('users').doc(fromUid).get(),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData || !userSnapshot.data!.exists) return const SizedBox();

                  final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                  final name = userData['name'] ?? 'Unknown';

                  return Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.deepPurple,
                        child: Icon(Icons.person, color: Colors.white),
                      ),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text("Wants to connect with you"),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check_circle, color: Colors.green),
                            onPressed: () => _acceptRequest(requestId, fromUid),
                          ),
                          IconButton(
                            icon: const Icon(Icons.cancel, color: Colors.red),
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

    batch.update(requestRef, {
       'status': 'accepted',
    });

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

    batch.update(requestRef, {
      'status': 'rejected',
    });

    await batch.commit();
  }
}
