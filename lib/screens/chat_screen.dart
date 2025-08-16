// Enhanced ChatScreen with Typing Indicator, Seen/Delivered Ticks, Soft Gradient Background & Polished 3D Message Bubbles

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class ChatScreen extends StatefulWidget {
  final String friendId;
  final String friendName;

  const ChatScreen({super.key, required this.friendId, required this.friendName});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  late final String chatId;
  String? myName;
  bool isFriendTyping = false;
  Map<String, Color> messageColors = {};

  @override
  void initState() {
    super.initState();
    chatId = _getChatId(currentUserId, widget.friendId);
    _fetchMyName();
    _listenToTyping();
  }

  void _listenToTyping() {
    FirebaseFirestore.instance.collection('chats').doc(chatId).snapshots().listen((doc) {
      if (doc.exists && doc.data() != null) {
        setState(() {
          isFriendTyping = doc.data()!['typing'] == widget.friendId;
        });
      }
    });
  }

  Future<void> _setTyping(bool typing) async {
    await FirebaseFirestore.instance.collection('chats').doc(chatId).set(
      {'typing': typing ? currentUserId : ''},
      SetOptions(merge: true),
    );
  }

  @override
  void dispose() {
    _setTyping(false);
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  String _getChatId(String uid1, String uid2) {
    return (uid1.compareTo(uid2) < 0) ? '${uid1}_$uid2' : '${uid2}_$uid1';
  }

  Future<void> _fetchMyName() async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
    if (doc.exists) {
      setState(() {
        myName = doc['name'] ?? 'Someone';
      });
    }
  }

  void _sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty) return;

    final message = {
      'sender': currentUserId,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 'text',
      'seen': false,
    };

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add(message);

    messageController.clear();
    _setTyping(false);
    _scrollToBottom();
    _sendPushNotificationToFriend(text);
  }

  Future<void> _sendPushNotificationToFriend(String messageText) async {
    try {
      final friendDoc = await FirebaseFirestore.instance.collection('users').doc(widget.friendId).get();
      final friendToken = friendDoc['fcmToken'];

      if (friendToken == null) return;

      const serverKey = 'YOUR_FIREBASE_SERVER_KEY_HERE';

      await http.post(
        Uri.parse('https://fcm.googleapis.com/fcm/send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'key=$serverKey',
        },
        body: jsonEncode({
          'to': friendToken,
          'notification': {
            'title': myName ?? 'New Message',
            'body': messageText,
          },
          'data': {
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            'senderId': currentUserId,
          }
        }),
      );
    } catch (e) {
      debugPrint('Push notification error: $e');
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _markMessageSeen(String docId) async {
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(docId)
        .update({'seen': true});
  }

  Color _getColor(String senderId) {
    if (!messageColors.containsKey(senderId)) {
      messageColors[senderId] = Theme.of(context).colorScheme.primary; // Changed to use theme primary color
    }
    return messageColors[senderId]!;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFECE9E6), Color(0xFFFFFFFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            AppBar(
              backgroundColor: Colors.purple,
              title: Row(
                children: [
                  const CircleAvatar(child: Icon(Icons.person, color: Colors.white)),
                  const SizedBox(width: 10),
                  Text(widget.friendName, style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              actions: [
                PopupMenuButton<String>(
                  onSelected: (value) {},
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'delete', child: Text("Delete Chat History")),
                  ],
                )
              ],
            ),
            if (isFriendTyping)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text("Typing...", style: TextStyle(color: Colors.grey)),
                ),
              ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('chats')
                    .doc(chatId)
                    .collection('messages')
                    .orderBy('timestamp')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final messages = snapshot.data!.docs;

                  return ListView.builder(
                    controller: scrollController,
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final msgData = msg.data() as Map<String, dynamic>;
                      final isMe = msgData['sender'] == currentUserId;

                      if (!isMe && msgData['seen'] == false) {
                        _markMessageSeen(msg.id);
                      }

                      final time = (msgData['timestamp'] as Timestamp?)?.toDate();
                      final formattedTime = time != null ? DateFormat.jm().format(time) : "...";
                      final color = _getColor(msgData['sender']);

                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.15),
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(20),
                              topRight: const Radius.circular(20),
                              bottomLeft: Radius.circular(isMe ? 20 : 0),
                              bottomRight: Radius.circular(isMe ? 0 : 20),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: color.withOpacity(0.4),
                                blurRadius: 4,
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment:
                            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              Text(
                                msgData['text'] ?? '',
                                style: const TextStyle(fontSize: 16),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    formattedTime,
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                                  const SizedBox(width: 4),
                                  if (isMe)
                                    Icon(
                                      msgData['seen'] == true ? Icons.done_all : Icons.check,
                                      size: 16,
                                      color: msgData['seen'] == true ? Theme.of(context).colorScheme.primary : Colors.grey,
                                    )
                                ],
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFFF0F3F9),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      style: const TextStyle(color: Colors.black), // FIX: ensures typed text is visible
                      onChanged: (text) => _setTyping(text.isNotEmpty),
                      decoration: InputDecoration(
                        hintText: "Type a message...",
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  CircleAvatar(
                    backgroundColor: Colors.purple,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
