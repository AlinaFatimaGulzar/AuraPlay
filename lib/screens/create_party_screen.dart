import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../screens/video_player_screen.dart';

class CreatePartyScreen extends StatefulWidget {
  @override
  _CreatePartyScreenState createState() => _CreatePartyScreenState();
}

class _CreatePartyScreenState extends State<CreatePartyScreen> {
  final TextEditingController _partyIdController = TextEditingController();
  final TextEditingController _partyNameController = TextEditingController();
  bool _isLoading = false;

  String? _selectedVideoId;
  String? _selectedVideoTitle;
  String? _selectedVideoUrl;

  Future<void> _createParty() async {
    final user = FirebaseAuth.instance.currentUser;
    final partyId = _partyIdController.text.trim();

    if (partyId.isEmpty || _selectedVideoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter Party ID and select a video')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final docSnapshot = await FirebaseFirestore.instance
        .collection('parties')
        .doc(partyId)
        .get();

    if (docSnapshot.exists) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Party ID already exists. Choose another one.')),
      );
      return;
    }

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
  }

  @override
  void dispose() {
    _partyIdController.dispose();
    _partyNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFEFEAF6),
      appBar: AppBar(
        title: Text('Create Party'),
        backgroundColor: Colors.purple, // changed from blue to purple
        elevation: 5,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: _isLoading
            ? Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
          child: Column(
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
                      style: TextStyle(color: Colors.black), // text while typing
                      decoration: InputDecoration(
                        labelText: 'Party ID',
                        labelStyle: TextStyle(color: Colors.purple), // label color
                        prefixIcon: Icon(Icons.vpn_key, color: Colors.purple),
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Colors.purple),
                        ),
                      ),
                    ),
                    SizedBox(height: 10),
                    TextField(
                      controller: _partyNameController,
                      style: TextStyle(color: Colors.black), // text while typing
                      decoration: InputDecoration(
                        labelText: 'Party Name',
                        labelStyle: TextStyle(color: Colors.purple),
                        prefixIcon: Icon(Icons.party_mode, color: Colors.purple),
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Colors.purple),
                        ),
                      ),
                    ),
                    SizedBox(height: 10),
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('Videos')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return CircularProgressIndicator();
                        }

                        if (!snapshot.hasData ||
                            snapshot.data!.docs.isEmpty) {
                          return Text("No videos available.");
                        }

                        final videoDocs = snapshot.data!.docs;

                        return DropdownButtonFormField<String>(
                          decoration: InputDecoration(
                            labelText: 'Select a Video',
                            labelStyle: TextStyle(color: Colors.purple),
                            prefixIcon:
                            Icon(Icons.video_library, color: Colors.purple),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Colors.purple),
                            ),
                          ),
                          value: _selectedVideoId,
                          isExpanded: true,
                          items: videoDocs.map((doc) {
                            final videoId = doc.id;
                            final title = doc['title'] ?? 'Untitled';
                            return DropdownMenuItem<String>(
                              value: videoId,
                              child: Text(title,
                                  overflow: TextOverflow.ellipsis),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedVideoId = val!;
                              final selectedDoc = videoDocs
                                  .firstWhere((doc) => doc.id == val);
                              _selectedVideoTitle =
                                  selectedDoc['title'] ?? 'Untitled';
                              _selectedVideoUrl =
                                  selectedDoc['videoUrl'] ?? '';
                            });
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: _createParty,
                icon: Icon(Icons.celebration_rounded),
                label: Text('Create Party'),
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
      ),
    );
  }
}
