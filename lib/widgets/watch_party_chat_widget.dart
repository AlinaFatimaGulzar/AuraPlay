import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WatchPartyChatWidget extends StatefulWidget {
  final String partyId;
  const WatchPartyChatWidget({required this.partyId});

  @override
  _WatchPartyChatWidgetState createState() => _WatchPartyChatWidgetState();
}

class _WatchPartyChatWidgetState extends State<WatchPartyChatWidget> {
  final _controller = TextEditingController();
  final _auth = FirebaseAuth.instance;

  void sendMessage() {
    if (_controller.text.trim().isEmpty) return;

    FirebaseFirestore.instance
        .collection('watch_parties')
        .doc(widget.partyId)
        .collection('chat')
        .add({
      'text': _controller.text.trim(),
      'sender': _auth.currentUser?.uid,
      'timestamp': FieldValue.serverTimestamp(),
    });

    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('watch_parties')
                  .doc(widget.partyId)
                  .collection('chat')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return Center(child: CircularProgressIndicator());

                final docs = snapshot.data!.docs;
                return ListView.builder(
                  reverse: true,
                  itemCount: docs.length,
                  itemBuilder: (ctx, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    return ListTile(
                      title: Text(data['text']),
                      subtitle: Text(data['sender']),
                    );
                  },
                );
              },
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(hintText: 'Type a message...'),
                ),
              ),
              IconButton(
                icon: Icon(Icons.send),
                onPressed: sendMessage,
              )
            ],
          ),
        )
      ],
    );
  }
}
