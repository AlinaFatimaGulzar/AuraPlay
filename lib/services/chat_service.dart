// 📁 1. chat_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatService {
  static String getChatId(String userId1, String userId2) {
    return (userId1.compareTo(userId2) < 0)
        ? '${userId1}_$userId2'
        : '${userId2}_$userId1';
  }

  static Stream<QuerySnapshot> getMessages(String chatId) {
    return FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp')
        .snapshots();
  }

  static Future<void> sendMessage(
      String chatId, String senderId, String text) async {
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add({
      'sender': senderId,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}
