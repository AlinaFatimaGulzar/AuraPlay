import 'package:cloud_firestore/cloud_firestore.dart';

class FriendService {
  final _firestore = FirebaseFirestore.instance;

  Future<void> sendFriendRequest(String fromUid, String toUid) async {
    await _firestore.collection('friend_requests').add({
      'from': fromUid,
      'to': toUid,
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await _firestore.collection('users').doc(toUid).update({
      'friendRequests': FieldValue.arrayUnion([fromUid])
    });
  }

  Future<void> acceptRequest(String requestId, String fromUid, String toUid) async {
    await _firestore.collection('friend_requests').doc(requestId).update({
      'status': 'accepted',
    });

    await _firestore.collection('users').doc(fromUid).update({
      'friends': FieldValue.arrayUnion([toUid])
    });
    await _firestore.collection('users').doc(toUid).update({
      'friends': FieldValue.arrayUnion([fromUid]),
      'friendRequests': FieldValue.arrayRemove([fromUid])
    });
  }

  Future<void> rejectRequest(String requestId, String toUid, String fromUid) async {
    await _firestore.collection('friend_requests').doc(requestId).update({
      'status': 'rejected',
    });

    await _firestore.collection('users').doc(toUid).update({
      'friendRequests': FieldValue.arrayRemove([fromUid])
    });
  }

  Future<bool> areFriends(String uid1, String uid2) async {
    final userDoc = await _firestore.collection('users').doc(uid1).get();
    final List<dynamic> friends = userDoc['friends'] ?? [];
    return friends.contains(uid2);
  }
}
