import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AvailablePartiesScreen extends StatelessWidget {
  const AvailablePartiesScreen({Key? key}) : super(key: key);

  void _joinParty(BuildContext context, String partyCode) {
    Navigator.pushReplacementNamed(
      context,
      '/partyLobby',
      arguments: {
        'partyCode': partyCode,
        'isHost': false,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final partiesRef = FirebaseFirestore.instance.collection('parties');

    return Scaffold(
      appBar: AppBar(
        title: Text('Available Watch Parties'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: partiesRef
            .where('isActive', isEqualTo: true)
            .where('started', isEqualTo: false)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('No active watch parties available.'),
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

              return Card(
                elevation: 4,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  title: Text(
                    videoTitle,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  subtitle: Text('Host: $hostId\nViewers: ${members.length}'),
                  trailing: ElevatedButton(
                    onPressed: () => _joinParty(context, partyCode),
                    child: const Text('Join'),
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
