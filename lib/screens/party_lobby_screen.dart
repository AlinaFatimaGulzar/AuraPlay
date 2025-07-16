import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PartyLobbyScreen extends StatefulWidget {
  final String partyId;
  final bool joinMode;

  const PartyLobbyScreen({
    Key? key,
    required this.partyId,
    required this.joinMode,
  }) : super(key: key);

  @override
  State<PartyLobbyScreen> createState() => _PartyLobbyScreenState();
}

class _PartyLobbyScreenState extends State<PartyLobbyScreen> {
  late Stream<DocumentSnapshot<Map<String, dynamic>>> partyStream;
  bool hasNavigated = false;

  @override
  void initState() {
    super.initState();
    partyStream = FirebaseFirestore.instance
        .collection('parties')
        .doc(widget.partyId)
        .snapshots();
  }

  Future<void> _startParty(String videoUrl) async {
    await FirebaseFirestore.instance
        .collection('parties')
        .doc(widget.partyId)
        .update({'started': true});
    _navigateToVideo();
  }

  void _navigateToVideo() {
    if (!hasNavigated) {
      setState(() {
        hasNavigated = true;
      });

      Navigator.pushNamed(
        context,
        '/videoPlayer',
        arguments: {'partyId': widget.partyId},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Party Lobby"),
        backgroundColor: Theme.of(context).primaryColor,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: partyStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data();
          if (data == null) {
            return const Center(
              child: Text("❌ Party not found", style: TextStyle(fontSize: 18)),
            );
          }

          List<String> members = List<String>.from(data['members'] ?? []);
          final isHost = data['hostId'] == currentUser?.uid;
          final hasStarted = data['started'] == true;
          final videoUrl = data['videoUrl'] ?? "";
          final partyName = data['partyName'] ?? "Watch Party";
          final movieTitle = data['movieTitle'] ?? "";

          if (hasStarted && !hasNavigated) {
            Future.microtask(() => _navigateToVideo());
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  partyName,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "🎬 Movie: $movieTitle",
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 30),
                const Text("👥 Members", style: TextStyle(fontSize: 20)),
                const SizedBox(height: 10),
                Expanded(
                  child: members.isEmpty
                      ? const Center(child: Text("No members joined yet."))
                      : ListView.builder(
                    itemCount: members.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: const Icon(Icons.person),
                        title: Text(members[index]),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                if (isHost && !hasStarted)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text("Start Party"),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 14,
                        ),
                        backgroundColor: Theme.of(context).primaryColor,
                      ),
                      onPressed: () => _startParty(videoUrl),
                    ),
                  ),
                if (!isHost && !hasStarted)
                  const Center(
                    child: Text(
                      "⌛ Waiting for host to start the party...",
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
