import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'video_player_screen.dart';

class JoinPartyScreen extends StatefulWidget {
  @override
  _JoinPartyScreenState createState() => _JoinPartyScreenState();
}

class _JoinPartyScreenState extends State<JoinPartyScreen> {
  final TextEditingController _partyIdController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  Future<void> _joinParty() async {
    final partyId = _partyIdController.text.trim();
    final user = FirebaseAuth.instance.currentUser;

    if (partyId.isEmpty) {
      setState(() => _error = "Party ID can't be empty");
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final doc = await FirebaseFirestore.instance.collection('parties').doc(partyId).get();
      if (!doc.exists) {
        setState(() {
          _isLoading = false;
          _error = "Party ID does not exist.";
        });
        return;
      }

      final members = List<String>.from(doc['members'] ?? []);
      if (!members.contains(user!.uid)) {
        members.add(user.uid);
        await FirebaseFirestore.instance.collection('parties').doc(partyId).update({
          'members': members,
        });
      }

      setState(() => _isLoading = false);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => VideoPlayerScreen(partyId: partyId),
        ),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = "Something went wrong. Please try again.";
      });
    }
  }

  @override
  void dispose() {
    _partyIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF7F3FF),
      appBar: AppBar(
        title: Text('Join Party'),
        backgroundColor: Colors.purple, // changed to purple
        elevation: 5,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: _isLoading
            ? Center(child: CircularProgressIndicator())
            : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 20),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _partyIdController,
                    style: TextStyle(color: Colors.black), // text visible while typing
                    decoration: InputDecoration(
                      labelText: 'Enter Party ID',
                      labelStyle: TextStyle(color: Colors.purple), // label in purple
                      prefixIcon: Icon(Icons.vpn_key, color: Colors.purple), // icon purple
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.purple), // underline purple
                      ),
                    ),
                  ),
                  SizedBox(height: 10),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(color: Colors.red, fontSize: 14),
                    ),
                ],
              ),
            ),
            SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: _joinParty,
              icon: Icon(Icons.group_add_rounded),
              label: Text('Join Party'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple, // changed to purple
                padding: EdgeInsets.symmetric(vertical: 15),
                textStyle: TextStyle(fontSize: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
