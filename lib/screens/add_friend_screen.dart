import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lib/sccreens/chat_hub_screen.dart'

class AddFriendScreen extends StatelessWidget {
  final currentUser = FirebaseAuth.instance.currentUser;

  Future<void> sendFriendRequest(String toUserId) async {
    final fromUserId = currentUser!.uid;

    if (fromUserId == toUserId) return;

    final existingRequest = await FirebaseFirestore.instance
        .collection('friend_requests')
        .where('from', isEqualTo: fromUserId)
        .where('to', isEqualTo: toUserId)
        .get();

    if (existingRequest.docs.isEmpty) {
      await FirebaseFirestore.instance.collection('friend_requests').add({
        'from': fromUserId,
        'to': toUserId,
        'status': 'pending',
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add Friends'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return Center(child: CircularProgressIndicator());

          final users = snapshot.data!.docs.where((doc) => doc.id != currentUser!.uid);

          return ListView(
            children: users.map((userDoc) {
              final data = userDoc.data() as Map<String, dynamic>;

              return Card(
                margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(Icons.person),
                  ),
                  title: Text(data['name'] ?? 'No Name'),
                  subtitle: Text(data['email'] ?? ''),
                  trailing: ElevatedButton(
                    child: Text('Add Friend'),
                    onPressed: () => sendFriendRequest(userDoc.id),
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
