import 'package:flutter/material.dart';

class PartyJoinedScreen extends StatelessWidget {
  final String partyCode;
  final String username;

  const PartyJoinedScreen({
    Key? key,
    required this.partyCode,
    required this.username,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Party Joined"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "You've successfully joined the party!",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Text("Party Code: $partyCode", style: const TextStyle(fontSize: 18)),
            Text("Username: $username", style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 30),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.popUntil(context, ModalRoute.withName('/home'));
                },
                child: const Text("Back to Home"),
              ),
            )
          ],
        ),
      ),
    );
  }
}
