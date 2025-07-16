import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ChatBox extends StatefulWidget {
  final String partyId;
  final Function(String) onSend;

  const ChatBox({super.key, required this.partyId, required this.onSend});

  @override
  State<ChatBox> createState() => _ChatBoxState();
}

class _ChatBoxState extends State<ChatBox> {
  final TextEditingController _controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final messageRef = FirebaseFirestore.instance
        .collection('watch_parties')
        .doc(widget.partyId)
        .collection('message')
        .orderBy('timestamp');

    return Column(
      children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: messageRef.snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const CircularProgressIndicator();
              final messages = snapshot.data!.docs;
              return ListView.builder(
                itemCount: messages.length,
                itemBuilder: (_, index) {
                  final msg = messages[index].data() as Map<String, dynamic>;
                  return ListTile(
                    title: Text(msg['sender'] ?? ''),
                    subtitle: Text(msg['message'] ?? ''),
                    trailing: Text(msg['reactions'] ?? ''),
                  );
                },
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(child: TextField(controller: _controller)),
              IconButton(
                icon: const Icon(Icons.send),
                onPressed: () {
                  if (_controller.text.trim().isNotEmpty) {
                    widget.onSend(_controller.text.trim());
                    _controller.clear();
                  }
                },
              )
            ],
          ),
        )
      ],
    );
  }
}
