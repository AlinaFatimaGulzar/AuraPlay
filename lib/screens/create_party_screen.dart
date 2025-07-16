import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'video_player_screen.dart';

class CreatePartyScreen extends StatefulWidget {
  const CreatePartyScreen({super.key});

  @override
  State<CreatePartyScreen> createState() => _CreatePartyScreenState();
}

class _CreatePartyScreenState extends State<CreatePartyScreen> {
  final TextEditingController _partyNameController = TextEditingController();
  bool _isLoading = false;

  List<Map<String, dynamic>> _videos = [];
  String? _selectedVideoId;
  String? _selectedVideoTitle;
  String? _selectedVideoUrl;

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  Future<void> _loadVideos() async {
    try {
      final snapshot =
      await FirebaseFirestore.instance.collection('Videos').get();
      final videoList = snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          'title': doc['title'],
          'videoUrl': doc['videoUrl'],
        };
      }).toList();

      setState(() => _videos = videoList);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load videos: $e")),
      );
    }
  }

  Future<void> _createParty() async {
    if (_partyNameController.text.isEmpty || _selectedVideoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter a party name and select a movie.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final partyId = const Uuid().v4();

      await FirebaseFirestore.instance.collection('parties').doc(partyId).set({
        'hostId': user?.uid,
        'partyName': _partyNameController.text.trim(),
        'videoId': _selectedVideoId,
        'videoTitle': _selectedVideoTitle,
        'videoUrl': _selectedVideoUrl,
        'createdAt': Timestamp.now(),
        'isActive': true,
        'started': false,
        'members': [user?.uid],
      });

      setState(() => _isLoading = false);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => VideoPlayerScreen(partyId: partyId),
        ),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error creating party: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color lavender = const Color(0xFFB57EDC); // Cute Lavender

    return Scaffold(
      backgroundColor: const Color(0xFFF4F0FA),
      appBar: AppBar(
        backgroundColor: lavender,
        title: const Text("Create Watch Party",
            style: TextStyle(color: Colors.white)),
        elevation: 8,
        shadowColor: lavender.withOpacity(0.4),
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: lavender.withOpacity(0.3),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Party Details",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5C5470),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _partyNameController,
                decoration: InputDecoration(
                  labelText: "Party Name",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.celebration_rounded),
                ),
              ),
              const SizedBox(height: 20),
              _videos.isEmpty
                  ? const CircularProgressIndicator()
                  : DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: "Select a Movie",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.movie_creation_outlined),
                ),
                items: _videos.map((video) {
                  return DropdownMenuItem<String>(
                    value: video['id'],
                    child: Text(video['title']),
                  );
                }).toList(),
                value: _selectedVideoId,
                onChanged: (selectedId) {
                  final selectedVideo = _videos.firstWhere(
                          (video) => video['id'] == selectedId);
                  setState(() {
                    _selectedVideoId = selectedId;
                    _selectedVideoTitle = selectedVideo['title'];
                    _selectedVideoUrl = selectedVideo['videoUrl'];
                  });
                },
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _createParty,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: lavender,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    "Create Party",
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
