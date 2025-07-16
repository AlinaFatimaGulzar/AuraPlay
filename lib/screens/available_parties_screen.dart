import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AvailablePartiesScreen extends StatelessWidget {
  const AvailablePartiesScreen({Key? key}) : super(key: key);

  void _joinParty(BuildContext context, String partyCode) {
    Navigator.pushReplacementNamed(context, '/partyLobby', arguments: {
      'partyCode': partyCode,
      'isHost': false,
    });
  }

  @override
  Widget build(BuildContext context) {
    final partiesRef = FirebaseFirestore.instance.collection('watchParties');

    return Scaffold(
      appBar: AppBar(
        title: Text('Available Watch Parties'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: partiesRef.where('partyStarted', isEqualTo: false).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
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
              final hostName = data['hostName'] ?? 'Host';
              final members = data['members'] as Map<String, dynamic>? ?? {};
              final videoTitle = data['videoTitle'] ?? 'Unknown Video';

              return Card(
                elevation: 5,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  title: Text(
                    videoTitle,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  subtitle: Text('Host: $hostName\nPlayers: ${members.length}'),
                  trailing: ElevatedButton(
                    onPressed: () => _joinParty(context, partyCode),
                    child: Text('Join'),
                    style: ElevatedButton.styleFrom(
                      shape: StadiumBorder(),
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
