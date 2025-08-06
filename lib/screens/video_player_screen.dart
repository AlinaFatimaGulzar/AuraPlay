import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:auraplay/widgets/emoji_picker_widget.dart';

class VideoPlayerScreen extends StatefulWidget {
  final String partyId;

  const VideoPlayerScreen({Key? key, required this.partyId}) : super(key: key);

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late YoutubePlayerController _youtubeController;
  bool _isLoading = true;
  String? _error;

  bool _isEmojiVisible = false;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String? _replyTo;
  String? currentUserId;
  String? currentUserName;
  int viewerCount = 0;
  late StreamSubscription viewerSub;

  bool _isFullScreen = false;

  @override
  void initState() {
    super.initState();
    loadUserDetails();
    loadVideo();
    joinParty();
  }

  Future<void> loadUserDetails() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      currentUserId = user.uid;
      currentUserName = user.displayName ?? "User";
      setState(() {});
    }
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

      final videoId = partySnapshot['videoId'];
      final videoSnapshot = await FirebaseFirestore.instance
          .collection('Videos')
          .doc(videoId)
          .get();

      if (!videoSnapshot.exists) {
        setState(() => _error = "Video not found");
        return;
      }

      final videoUrl = videoSnapshot['videoUrl'];
      final ytId = YoutubePlayer.convertUrlToId(videoUrl);
      if (ytId == null) {
        setState(() => _error = "Invalid YouTube video URL");
        return;
      }

      _youtubeController = YoutubePlayerController(
        initialVideoId: ytId,
        flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
      )..addListener(() {
        if (_youtubeController.value.isFullScreen != _isFullScreen) {
          setState(() {
            _isFullScreen = _youtubeController.value.isFullScreen;
            if (_isFullScreen) {
              SystemChrome.setPreferredOrientations([
                DeviceOrientation.landscapeLeft,
                DeviceOrientation.landscapeRight,
              ]);
            } else {
              SystemChrome.setPreferredOrientations([
                DeviceOrientation.portraitUp,
              ]);
            }
          });
        }
      });

      listenToViewerCount();

      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _error = "Error loading video: $e");
    }
  }

  void listenToViewerCount() {
    viewerSub = FirebaseFirestore.instance
        .collection('parties')
        .doc(widget.partyId)
        .snapshots()
        .listen((doc) {
      final members = doc['members'] as List<dynamic>? ?? [];
      setState(() {
        viewerCount = members.length;
      });
    });
  }

  Future<void> joinParty() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final docRef = FirebaseFirestore.instance
          .collection('parties')
          .doc(widget.partyId);

      await docRef.update({
        'members': FieldValue.arrayUnion([user.uid]),
      });
    }
  }

  Future<void> leaveParty() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('parties')
          .doc(widget.partyId)
          .update({
        'members': FieldValue.arrayRemove([user.uid]),
      });
    }
  }

  Future<bool> _onWillPop() async {
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Party?'),
        content: const Text('Are you sure you want to leave this party?'),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          ElevatedButton(
            child: const Text('Leave'),
            onPressed: () {
              leaveParty();
              Navigator.of(context).pop(true);
            },
          ),
        ],
      ),
    ) ??
        false;
  }

  @override
  void dispose() {
    viewerSub.cancel();
    _youtubeController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void sendMessage(String text) async {
    if (text.trim().isEmpty || currentUserId == null) return;

    await FirebaseFirestore.instance
        .collection('parties')
        .doc(widget.partyId)
        .collection('messages')
        .add({
      'text': text.trim(),
      'timestamp': FieldValue.serverTimestamp(),
      'senderId': currentUserId,
      'senderName': currentUserName ?? 'User',
      if (_replyTo != null) 'replyTo': _replyTo,
    });

    _messageController.clear();
    setState(() {
      _replyTo = null;
    });

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(child: Text(_error!))
              : Column(
            children: [
              // AppBar
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF6C63FF),
                  borderRadius:
                  BorderRadius.vertical(bottom: Radius.circular(20)),
                ),
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () async {
                        bool confirm = await _onWillPop();
                        if (confirm) Navigator.pop(context);
                      },
                    ),
                    const Text(
                      'Watch Party Video',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.group, color: Colors.white, size: 18),
                        const SizedBox(width: 4),
                        Text(
                          '$viewerCount',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Video Player
              Padding(
                padding: const EdgeInsets.all(10.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: YoutubePlayer(
                    controller: _youtubeController,
                    showVideoProgressIndicator: true,
                    onEnded: (_) {
                      _youtubeController.seekTo(Duration.zero);
                    },
                  ),
                ),
              ),

              // Chat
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
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final data = msg.data() as Map<String, dynamic>;
                        final isMe = data['senderId'] == currentUserId;

                        return Container(
                          margin: const EdgeInsets.symmetric(
                              vertical: 4, horizontal: 8),
                          alignment: isMe
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? const Color(0xFF6C63FF)
                                  : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data['senderName'] ?? 'User',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isMe
                                        ? Colors.white70
                                        : Colors.black54,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  data['text'] ?? '',
                                  style: TextStyle(
                                    color: isMe
                                        ? Colors.white
                                        : Colors.black87,
                                    fontSize: 16,
                                  ),
                                ),
                                if (data['replyTo'] != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Text(
                                      "↪ ${data['replyTo']}",
                                      style: TextStyle(
                                        fontStyle: FontStyle.italic,
                                        fontSize: 12,
                                        color: isMe
                                            ? Colors.white60
                                            : Colors.grey.shade700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              if (_replyTo != null)
                Container(
                  color: Colors.grey.shade200,
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Expanded(child: Text("Replying to: $_replyTo")),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _replyTo = null),
                      )
                    ],
                  ),
                ),

              // Chat Input
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: TextField(
                        controller: _messageController,
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send,
                        color: Color(0xFF6C63FF)),
                    onPressed: () =>
                        sendMessage(_messageController.text),
                  ),
                ],
              ),

              if (_isEmojiVisible)
                EmojiPickerWidget(
                  onEmojiSelected: (emoji) {
                    setState(() {
                      _messageController.text += emoji;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
