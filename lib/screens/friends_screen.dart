import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'chat_screen.dart'; // upcoming screen

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({Key? key}) : super(key: key);

  @override
  _FriendsScreenState createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  List<Map<String, dynamic>> friendsData = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchFriends();
  }

  Future<void> fetchFriends() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // User not logged in
      setState(() {
        isLoading = false;
      });
      return;
    }

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    if (!userDoc.exists) {
      print("User document does not exist");
      setState(() {
        isLoading = false;
      });
      return;
    }

    final data = userDoc.data();
    if (data == null) {
      print("User document data is null");
      setState(() {
        isLoading = false;
      });
      return;
    }

    final List<dynamic>? friendsList = data['friends'];

    if (friendsList == null || friendsList.isEmpty) {
      print("No friends found");
      setState(() {
        isLoading = false;
      });
      return;
    }

    List<Map<String, dynamic>> loadedFriends = [];

    for (String friendUid in friendsList) {
      final friendDoc = await FirebaseFirestore.instance.collection('users').doc(friendUid).get();
      if (friendDoc.exists) {
        final friendData = friendDoc.data();
        if (friendData != null) {
          loadedFriends.add(friendData);
        }
      }
    }

    setState(() {
      friendsData = loadedFriends;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (friendsData.isEmpty) {
      return const Center(child: Text("You have no friends yet."));
    }

    return ListView.builder(
      itemCount: friendsData.length,
      itemBuilder: (context, index) {
        final friend = friendsData[index];
        return ListTile(
          leading: CircleAvatar(
            child: Text(friend['name'] != null ? friend['name'][0] : '?'),
          ),
          title: Text(friend['name'] ?? 'No name'),
          subtitle: Text(friend['email'] ?? ''),
          onTap: () {
            // Optionally navigate to friend's profile or start chat
          },
        );
      },
    );
  }
}
