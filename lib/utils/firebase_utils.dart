import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class FirebaseUtils {
  // ✅ Ensures Firebase is initialized before use
  static Future<void> ensureInitialized() async {
    await Firebase.initializeApp();
  }

  // ✅ Creates user in Firestore if not already present
  static Future<void> createUserIfNotExists(User user) async {
    final userDoc = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final docSnapshot = await userDoc.get();

    if (!docSnapshot.exists) {
      await userDoc.set({
        'name': user.displayName ?? 'New User',
        'email or phone': user.email ?? user.phoneNumber ?? '',
        'friends': [],
        'friendRequests': [],
      });
    }
  }
}
