import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:auraplay/services/notification_service.dart'; // ✅ Don't forget to import this

class ChatSection extends StatefulWidget {
  final String partyId;

  const ChatSection({super.key, required this.partyId});

  @override
  State<ChatSection> createState() => _ChatSectionState();
}

class _ChatSectionState extends State<ChatSection> {
  final TextEditingController _messageController = TextEditingController();
  final user = FirebaseAuth.instance.currentUser;

  Future<void> sendNotificationToOtherUsers(String message) async {
    final currentUserId = user?.uid;
    if (currentUserId == null) return;

    final userSnapshot = await FirebaseFirestore.instance.collection('users').get();
    for (var doc in userSnapshot.docs) {
      if (doc.id != currentUserId && doc['fcmtoken'] != null) {
        await NotificationService.sendPushNotification(
          token: doc['fcmtoken'],
          title: 'New Message',
          body: message,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          '💬 Live Chat',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('parties')
                .doc(widget.partyId)
                .collection('messages')
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

              final messages = snapshot.data!.docs;

              return ListView.builder(
                reverse: true,
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  final isMe = msg['senderId'] == user?.uid;

                  return Align(
                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                      decoration: BoxDecoration(
                        color: isMe ? Colors.deepPurple : Colors.grey[800],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment:
                        isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg['senderName'] ?? 'Guest',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            msg['message'] ?? '',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Type your message...",
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.send, color: Colors.purpleAccent),
              onPressed: () async {
                final message = _messageController.text.trim();
                if (message.isEmpty) return;

                await FirebaseFirestore.instance
                    .collection('parties')
                    .doc(widget.partyId)
                    .collection('messages')
                    .add({
                  'senderId': user?.uid,
                  'senderName': user?.phoneNumber ?? 'Guest',
                  'message': message,
                  'timestamp': FieldValue.serverTimestamp(),
                });

                await sendNotificationToOtherUsers(message);
                _messageController.clear();
              },
            )
          ],
        ),
      ],
    );
  }
}
