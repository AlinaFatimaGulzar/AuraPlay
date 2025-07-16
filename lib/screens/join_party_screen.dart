import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'party_lobby_screen.dart';

class JoinPartyScreen extends StatefulWidget {
  const JoinPartyScreen({Key? key}) : super(key: key);

  @override
  State<JoinPartyScreen> createState() => _JoinPartyScreenState();
}

class _JoinPartyScreenState extends State<JoinPartyScreen> {
  final TextEditingController _partyCodeController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _joinParty() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final partyCode = _partyCodeController.text.trim();

    if (partyCode.isEmpty) {
      setState(() {
        _errorMessage = '⚠️ Please enter a party code.';
        _isLoading = false;
      });
      return;
    }

    try {
      final partyDoc = _firestore.collection('parties').doc(partyCode);
      final snapshot = await partyDoc.get();

      if (!snapshot.exists) {
        setState(() {
          _errorMessage = '❌ Party with this code does not exist.';
          _isLoading = false;
        });
        return;
      }

      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        setState(() {
          _errorMessage = '❌ You must be logged in to join a party.';
          _isLoading = false;
        });
        return;
      }

      // Add current user to members list if not already added
      List<dynamic> members = snapshot['members'] ?? [];
      if (!members.contains(userId)) {
        members.add(userId);
        await partyDoc.update({'members': members});
      }

      setState(() => _isLoading = false);

      // Navigate to PartyLobbyScreen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PartyLobbyScreen(
            partyId: partyCode,
            joinMode: true,
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _errorMessage = '❌ Failed to join party: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _partyCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Join Watch Party'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const SizedBox(height: 30),
            TextField(
              controller: _partyCodeController,
              decoration: InputDecoration(
                labelText: 'Enter Party Code',
                labelStyle: const TextStyle(color: Colors.black87),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.vpn_key),
              ),
            ),
            const SizedBox(height: 20),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            const SizedBox(height: 20),
            _isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton.icon(
              onPressed: _joinParty,
              icon: const Icon(Icons.group),
              label: const Text('Join Party'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurpleAccent,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
