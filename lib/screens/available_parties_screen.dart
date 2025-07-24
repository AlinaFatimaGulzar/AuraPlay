import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'video_player_screen.dart'; // <-- ✅ Add your actual video player screen import

class AvailablePartiesScreen extends StatelessWidget {
  const AvailablePartiesScreen({Key? key}) : super(key: key);

  void _joinParty(BuildContext context, String partyCode) async {
    final docSnapshot = await FirebaseFirestore.instance
        .collection('parties')
        .doc(partyCode)
        .get();

    if (!docSnapshot.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Party not found')),
      );
      return;
    }

    final data = docSnapshot.data()!;
    final videoUrl = data['videoUrl']; // 🔁 Make sure your party document includes `videoUrl`
    final videoTitle = data['videoTitle'] ?? 'Untitled';
    final currentPosition = data['currentPosition'] ?? 0;

    // 👇 Navigate to video screen with party details
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(
          partyCode: partyCode,
          videoUrl: videoUrl,
          videoTitle: videoTitle,
          isHost: false,
          initialPosition: currentPosition,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final partiesRef = FirebaseFirestore.instance.collection('parties');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Available Watch Parties'),
        backgroundColor: Colors.deepPurple,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2C2C54), Color(0xFF1B1B2F)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: StreamBuilder<QuerySnapshot>(
          stream: partiesRef.where('isActive', isEqualTo: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.white));
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(
                child: Text(
                  'No active watch parties available.',
                  style: TextStyle(color: Colors.white70),
                ),
              );
            }

            final parties = snapshot.data!.docs;

            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: parties.length,
              itemBuilder: (context, index) {
                final doc = parties[index];
                final data = doc.data() as Map<String, dynamic>;
                final partyCode = doc.id;
                final hostId = data['hostId'] ?? 'Unknown';
                final members = data['members'] as List<dynamic>? ?? [];
                final videoTitle = data['videoTitle'] ?? 'Untitled';
                final started = data['started'] == true;

                return Card(
                  color: Colors.deepPurple.shade400.withOpacity(0.9),
                  elevation: 6,
                  margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                    title: Text(
                      videoTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                    subtitle: Text(
                      'Host: $hostId\nViewers: ${members.length}${started ? ' (Live)' : ''}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    trailing: ElevatedButton(
                      onPressed: () => _joinParty(context, partyCode),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.greenAccent.shade400,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      ),
                      child: const Text(
                        'Join',
                        style: TextStyle(color: Colors.black),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
