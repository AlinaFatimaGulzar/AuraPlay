import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:auraplay/widgets/chat_section.dart';
import 'package:auraplay/widgets/emoji_picker_widget.dart';
import 'package:auraplay/widgets/chat_message_bubble.dart';

class VideoPlayerScreen extends StatefulWidget {
  final String partyId;

  const VideoPlayerScreen({Key? key, required this.partyId}) : super(key: key);

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  YoutubePlayerController? _youtubeController;
  bool _isLoading = true;
  String? _error;

  bool _isEmojiVisible = false;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    loadVideo();
  }

  Future<void> loadVideo() async {
    try {
      final partySnapshot = await FirebaseFirestore.instance
          .collection('parties')
          .doc(widget.partyId)
          .get();

      if (!partySnapshot.exists) {
        setState(() => _error = "Party not found");
        return;
      }

      final partyData = partySnapshot.data() as Map<String, dynamic>;
      final videoId = partyData['videoId'];

      if (videoId == null) {
        setState(() => _error = "No video selected");
        return;
      }

      final videoSnapshot = await FirebaseFirestore.instance
          .collection('Videos')
          .doc(videoId)
          .get();

      if (!videoSnapshot.exists) {
        setState(() => _error = "Video not found");
        return;
      }

      final videoData = videoSnapshot.data() as Map<String, dynamic>;
      final videoUrl = videoData['videoUrl'];

      if (videoUrl == null || videoUrl.isEmpty) {
        setState(() => _error = "Invalid YouTube URL");
        return;
      }

      final ytId = YoutubePlayer.convertUrlToId(videoUrl);
      if (ytId == null) {
        setState(() => _error = "Unable to extract YouTube video ID");
        return;
      }

      _youtubeController = YoutubePlayerController(
        initialVideoId: ytId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
        ),
      );

      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _error = "Error: $e");
    }
  }

  @override
  void dispose() {
    _youtubeController?.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    await FirebaseFirestore.instance
        .collection('parties')
        .doc(widget.partyId)
        .collection('messages')
        .add({
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'sender': 'User',
    });

    _messageController.clear();

    // Add short delay to ensure the new message appears before scrolling
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FD),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFE6E6FA) // Light lavender
        ))
            : _error != null
            ? Center(child: Text(_error!, style: const TextStyle(color: Colors.redAccent)))
            : Column(
          children: [
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFD6C6F2), Color(0xFFE4D9F7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purpleAccent.withOpacity(0.2),
                      blurRadius: 30,
                      spreadRadius: 1,
                      offset: const Offset(0, 12),
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: YoutubePlayer(
                    controller: _youtubeController!,
                    showVideoProgressIndicator: true,
                    progressIndicatorColor: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: Icon(_youtubeController!.value.isPlaying
                  ? Icons.pause
                  : Icons.play_arrow),
              label: Text(_youtubeController!.value.isPlaying ? "Pause" : "Play"),
              onPressed: () {
                setState(() {
                  if (_youtubeController!.value.isPlaying) {
                    _youtubeController!.pause();
                  } else {
                    _youtubeController!.play();
                  }
                });
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                backgroundColor: const Color(0xFFCBB6F5),
                foregroundColor: Colors.white,
                shadowColor: const Color(0xFFE6E6FA),
                elevation: 10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('parties')
                          .doc(widget.partyId)
                          .collection('messages')
                          .orderBy('timestamp')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final messages = snapshot.data!.docs;
                        return ListView.builder(
                          controller: _scrollController,
                          reverse: true,
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final data = messages[messages.length - 1 - index].data() as Map<String, dynamic>;
                            return ChatMessageBubble(
                              message: data['text'] ?? '',
                              sender: data['sender'] ?? 'User',
                              isMe: data['sender'] == 'User',
                            );
                          },
                        );

                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            decoration: InputDecoration(
                              hintText: 'Type a message...',
                              fillColor: Colors.white,
                              filled: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.emoji_emotions_outlined),
                          onPressed: () => setState(() => _isEmojiVisible = !_isEmojiVisible),
                        ),
                        IconButton(
                          icon: const Icon(Icons.send, color: Colors.deepPurple),
                          onPressed: () => sendMessage(_messageController.text),
                        )
                      ],
                    ),
                  ),
                  if (_isEmojiVisible)
                    EmojiPickerWidget(
                      onEmojiSelected: (emoji) {
                        _messageController.text += emoji;
                      },
                    )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
