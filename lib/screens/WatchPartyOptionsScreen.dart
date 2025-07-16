import 'package:flutter/material.dart';
import 'party_lobby_screen.dart';
import 'package:auraplay/screens/available_parties_screen.dart';
import 'package:auraplay/screens/create_party_screen.dart';


class WatchPartyOptionsScreen extends StatelessWidget {
  const WatchPartyOptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Watch Party Options"),
        backgroundColor: theme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListTile(
            leading: const Icon(Icons.add_circle, color: Colors.green),
            title: const Text("Create Party"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) =>  CreatePartyScreen()),
              );
            },
          ),
          const Divider(),

          ListTile(
            leading: const Icon(Icons.login, color: Colors.blue),
            title: const Text("Join Party"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PartyLobbyScreen(
                    partyId: 'party-123', // placeholder, replace with user input if needed
                    joinMode: true,
                  ),
                ),
              );
            },
          ),
          const Divider(),

          ListTile(
            leading: const Icon(Icons.group, color: Colors.orange),
            title: const Text("Available Parties"),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AvailablePartiesScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
