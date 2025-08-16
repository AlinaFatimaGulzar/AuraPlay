import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:auraplay/widgets/emoji_picker_widget.dart';
import 'package:provider/provider.dart';

// Assume you have a ThemeProvider class like this:
// class ThemeProvider extends ChangeNotifier {
//   bool get isDarkMode => true; // Your theme logic
//   Color get primaryColor => Colors.cyan; // Your primary color
//   Color get backgroundColor => Colors.black; // Your background color
//   // Add other theme properties as needed
// }

class VideoPlayerScreen extends StatefulWidget {
  final String partyId;

  const VideoPlayerScreen({Key? key, required this.partyId}) : super(key: key);

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen>
    with TickerProviderStateMixin {
  late YoutubePlayerController _youtubeController;
  bool _isLoading = true;
  String? _error;

  bool _isEmojiVisible = false;
  bool _isChatExpanded = false;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _messageFocusNode = FocusNode();

  Map<String, dynamic>? _replyToMessage;
  String? currentUserId;
  String? currentUserName;
  int viewerCount = 0;
  late StreamSubscription viewerSub;

  bool _isFullScreen = false;
  bool _showReactions = false;

  // Animation controllers
  late AnimationController _chatAnimationController;
  late AnimationController _reactionAnimationController;
  late AnimationController _messageAnimationController;

  // Animations
  late Animation<double> _chatSlideAnimation;
  late Animation<double> _reactionScaleAnimation;
  late Animation<Offset> _messageSlideAnimation;

  // Reactions
  List<ReactionBubble> _activeReactions = [];
  Timer? _reactionTimer;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    loadUserDetails();
    loadVideo();
    joinParty();

    // Listen to keyboard visibility
    _messageFocusNode.addListener(() {
      if (_messageFocusNode.hasFocus) {
        setState(() {
          _isEmojiVisible = false;
        });
      }
    });
  }

  void _initAnimations() {
    _chatAnimationController = AnimationController(
      duration: Duration(milliseconds: 400),
      vsync: this,
    );

    _reactionAnimationController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );

    _messageAnimationController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );

    _chatSlideAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _chatAnimationController, curve: Curves.easeInOutCubic),
    );

    _reactionScaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _reactionAnimationController, curve: Curves.elasticOut),
    );

    _messageSlideAnimation = Tween<Offset>(
      begin: Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _messageAnimationController,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void dispose() {
    _chatAnimationController.dispose();
    _reactionAnimationController.dispose();
    _messageAnimationController.dispose();
    _reactionTimer?.cancel();
    viewerSub.cancel();
    _youtubeController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    _messageFocusNode.dispose();
    super.dispose();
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

      final videoIdRaw = partySnapshot['videoId'];
      final videoId = videoIdRaw.toString();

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
      barrierDismissible: false,
      builder: (context) {
        // Get theme from provider
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;

        return AlertDialog(
          backgroundColor: isDark ? Colors.grey[900] : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.exit_to_app, color: Colors.redAccent, size: 28),
              SizedBox(width: 12),
              Text(
                'Leave Party?',
                style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontWeight: FontWeight.bold
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to leave this watch party? You can always rejoin later!',
            style: TextStyle(
                color: isDark ? Colors.grey[300] : Colors.grey[700],
                fontSize: 16
            ),
          ),
          actions: [
            TextButton(
              child: Text(
                'Stay',
                style: TextStyle(
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    fontSize: 16
                ),
              ),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.redAccent, Colors.red[700]!],
                ),
                borderRadius: BorderRadius.circular(25),
              ),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Text(
                  'Leave Party',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  leaveParty();
                  Navigator.of(context).pop(true);
                },
              ),
            ),
          ],
        );
      },
    ) ?? false;
  }

  void sendMessage(String text) async {
    if (text.trim().isEmpty || currentUserId == null) return;

    _messageAnimationController.forward();

    final messageData = {
      'text': text.trim(),
      'timestamp': FieldValue.serverTimestamp(),
      'senderId': currentUserId,
      'senderName': currentUserName ?? 'User',
    };

    // Add reply data if replying to a message
    if (_replyToMessage != null) {
      messageData['replyTo'] = {
        'messageId': _replyToMessage!['id'],
        'text': _replyToMessage!['text'],
        'senderName': _replyToMessage!['senderName'],
      };
    }

    await FirebaseFirestore.instance
        .collection('parties')
        .doc(widget.partyId)
        .collection('messages')
        .add(messageData);

    _messageController.clear();
    setState(() {
      _replyToMessage = null;
    });

    // Auto-scroll to bottom
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    _messageAnimationController.reverse();
  }

  void _sendReaction(String emoji) {
    // Add reaction to Firestore
    FirebaseFirestore.instance
        .collection('parties')
        .doc(widget.partyId)
        .collection('reactions')
        .add({
      'emoji': emoji,
      'timestamp': FieldValue.serverTimestamp(),
      'senderId': currentUserId,
      'senderName': currentUserName ?? 'User',
    });

    // Show local reaction animation
    _showLocalReaction(emoji);
  }

  void _showLocalReaction(String emoji) {
    final random = Random();
    final reaction = ReactionBubble(
      emoji: emoji,
      left: random.nextDouble() * (MediaQuery.of(context).size.width - 100),
      animationController: AnimationController(
        duration: Duration(milliseconds: 2000),
        vsync: this,
      ),
    );

    setState(() {
      _activeReactions.add(reaction);
    });

    reaction.animationController.forward().then((_) {
      setState(() {
        _activeReactions.remove(reaction);
      });
      reaction.animationController.dispose();
    });
  }

  void _setReplyMessage(Map<String, dynamic> messageData, String messageId) {
    setState(() {
      _replyToMessage = {
        'id': messageId,
        'text': messageData['text'],
        'senderName': messageData['senderName'],
      };
    });
    _messageFocusNode.requestFocus();
  }

  Widget _buildHeader() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark ? [
            Color(0xFF1a1a2e),
            Color(0xFF16213e),
            Color(0xFF0f3460),
          ] : [
            theme.primaryColor.withOpacity(0.1),
            theme.primaryColor.withOpacity(0.05),
            Colors.white,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.1),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          // Back button with glow effect
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  Colors.white.withOpacity(isDark ? 0.1 : 0.3),
                  Colors.white.withOpacity(isDark ? 0.05 : 0.1)
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.primaryColor.withOpacity(0.3),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: IconButton(
              icon: Icon(
                  Icons.arrow_back_ios_new,
                  color: isDark ? Colors.white : Colors.black87,
                  size: 22
              ),
              onPressed: () async {
                bool confirm = await _onWillPop();
                if (confirm) Navigator.pop(context);
              },
            ),
          ),

          Expanded(
            child: Column(
              children: [
                Text(
                  '🎬 Watch Party',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 4),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: theme.primaryColor.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withOpacity(0.5),
                              blurRadius: 4,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.people, color: theme.primaryColor, size: 16),
                      SizedBox(width: 4),
                      Text(
                        '$viewerCount watching',
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Chat toggle button
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: _isChatExpanded
                    ? [theme.primaryColor, theme.primaryColor.withOpacity(0.8)]
                    : [
                  Colors.white.withOpacity(isDark ? 0.1 : 0.3),
                  Colors.white.withOpacity(isDark ? 0.05 : 0.1)
                ],
              ),
              boxShadow: _isChatExpanded ? [
                BoxShadow(
                  color: theme.primaryColor.withOpacity(0.5),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ] : [],
            ),
            child: IconButton(
              icon: Icon(
                _isChatExpanded ? Icons.chat : Icons.chat_bubble_outline,
                color: _isChatExpanded ? Colors.white : (isDark ? Colors.white : Colors.black87),
                size: 22,
              ),
              onPressed: () {
                setState(() {
                  _isChatExpanded = !_isChatExpanded;
                  if (!_isChatExpanded) {
                    _isEmojiVisible = false;
                    _messageFocusNode.unfocus();
                  }
                });
                if (_isChatExpanded) {
                  _chatAnimationController.forward();
                } else {
                  _chatAnimationController.reverse();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPlayer() {
    return Container(
      margin: EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            YoutubePlayer(
              controller: _youtubeController,
              showVideoProgressIndicator: true,
              progressIndicatorColor: Theme.of(context).primaryColor,
              onEnded: (_) {
                _youtubeController.seekTo(Duration.zero);
              },
            ),

            // Reaction overlay
            ..._activeReactions.map((reaction) =>
                AnimatedBuilder(
                  animation: reaction.animationController,
                  builder: (context, child) {
                    return Positioned(
                      left: reaction.left,
                      bottom: 20 + (reaction.animationController.value * 100),
                      child: Opacity(
                        opacity: 1 - reaction.animationController.value,
                        child: Transform.scale(
                          scale: 1 + (reaction.animationController.value * 0.5),
                          child: Text(
                            reaction.emoji,
                            style: TextStyle(fontSize: 30),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    List<String> reactions = ['👍', '❤️', '😂', '😮', '😢', '😡'];

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      padding: EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.black.withOpacity(0.1)
            : Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.1)
                : Colors.grey.withOpacity(0.3)
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.1),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: reactions.map((emoji) =>
            GestureDetector(
              onTap: () => _sendReaction(emoji),
              child: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(isDark ? 0.1 : 0.3),
                ),
                child: Text(
                  emoji,
                  style: TextStyle(fontSize: 24),
                ),
              ),
            ),
        ).toList(),
      ),
    );
  }

  Widget _buildChatSection() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final maxChatHeight = screenHeight * 0.5;

    return AnimatedContainer(
      duration: Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
      height: _isChatExpanded ? maxChatHeight : 0,
      child: AnimatedBuilder(
        animation: _chatSlideAnimation,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, (1 - _chatSlideAnimation.value) * maxChatHeight * 0.3),
            child: Opacity(
              opacity: _chatSlideAnimation.value,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isDark ? [
                      Colors.grey[900]!,
                      Colors.black,
                    ] : [
                      Colors.white,
                      Colors.grey[50]!,
                    ],
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                  boxShadow: [
                    BoxShadow(
                      color: theme.primaryColor.withOpacity(0.1),
                      blurRadius: 20,
                      offset: Offset(0, -5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Chat header
                    Container(
                      padding: EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: isDark ? Colors.grey[600] : Colors.grey[400],
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          SizedBox(width: 12),
                          Icon(Icons.chat_bubble, color: theme.primaryColor, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Live Chat',
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black87,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Messages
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
                            return Center(
                              child: CircularProgressIndicator(
                                color: theme.primaryColor,
                                strokeWidth: 2,
                              ),
                            );
                          }

                          final messages = snapshot.data!.docs;

                          return ListView.builder(
                            controller: _scrollController,
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final msg = messages[index];
                              final data = msg.data() as Map<String, dynamic>;
                              final isMe = data['senderId'] == currentUserId;

                              return _buildChatMessage(data, isMe, msg.id);
                            },
                          );
                        },
                      ),
                    ),

                    // Reply indicator
                    if (_replyToMessage != null) _buildReplyIndicator(),

                    // Message input
                    _buildMessageInput(),

                    // Add padding for keyboard
                    if (keyboardHeight > 0)
                      SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildChatMessage(Map<String, dynamic> data, bool isMe, String messageId) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onLongPress: () => _setReplyMessage(data, messageId),
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) ...[
              _buildAvatar(data['senderName'] ?? 'User'),
              SizedBox(width: 8),
            ],

            Flexible(
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.7,
                ),
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  gradient: isMe
                      ? LinearGradient(colors: [theme.primaryColor, theme.primaryColor.withOpacity(0.8)])
                      : LinearGradient(colors: isDark
                      ? [Colors.grey[800]!, Colors.grey[700]!]
                      : [Colors.grey[100]!, Colors.grey[200]!]
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(isMe ? 18 : 4),
                    topRight: Radius.circular(isMe ? 4 : 18),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isMe ? theme.primaryColor : (isDark ? Colors.grey[700]! : Colors.grey[300]!))
                          .withOpacity(0.3),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isMe)
                      Text(
                        data['senderName'] ?? 'User',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.primaryColor,
                          fontSize: 12,
                        ),
                      ),
                    if (!isMe) SizedBox(height: 4),

                    // Reply indicator
                    if (data['replyTo'] != null)
                      Container(
                        margin: EdgeInsets.only(bottom: 8),
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(isMe ? 0.2 : 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "↪ Replying to ${data['replyTo']['senderName']}",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                                color: isMe ? Colors.white70 : (isDark ? Colors.white60 : Colors.black54),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              data['replyTo']['text'] ?? '',
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                fontSize: 12,
                                color: isMe ? Colors.white70 : (isDark ? Colors.white60 : Colors.black54),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                    Text(
                      data['text'] ?? '',
                      style: TextStyle(
                        color: isMe
                            ? Colors.white
                            : (isDark ? Colors.white : Colors.black87),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (isMe) ...[
              SizedBox(width: 8),
              _buildAvatar(currentUserName ?? 'You'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String name) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            _getColorFromName(name),
            _getColorFromName(name).withOpacity(0.7),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: _getColorFromName(name).withOpacity(0.3),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          _getInitials(name),
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Color _getColorFromName(String name) {
    List<Color> colors = [
      Colors.cyan,
      Colors.purple,
      Colors.orange,
      Colors.green,
      Colors.pink,
      Colors.indigo,
      Colors.teal,
      Colors.red,
    ];
    return colors[name.hashCode.abs() % colors.length];
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'U';
    List<String> parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, min(2, name.length)).toUpperCase();
  }

  Widget _buildReplyIndicator() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.primaryColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.reply, color: theme.primaryColor, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Replying to ${_replyToMessage!['senderName']}",
                  style: TextStyle(
                    color: theme.primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  _replyToMessage!['text'],
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black54,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _replyToMessage = null),
            child: Container(
              padding: EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.grey.withOpacity(0.2),
              ),
              child: Icon(Icons.close, color: Colors.grey, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        border: Border(
          top: BorderSide(
              color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
              width: 1
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  theme.primaryColor.withOpacity(0.2),
                  theme.primaryColor.withOpacity(0.1)
                ],
              ),
            ),
            child: IconButton(
              icon: Icon(Icons.emoji_emotions, color: theme.primaryColor),
              onPressed: () {
                _messageFocusNode.unfocus();
                setState(() {
                  _isEmojiVisible = !_isEmojiVisible;
                });
              },
            ),
          ),

          SizedBox(width: 8),

          Expanded(
            child: Container(
              constraints: BoxConstraints(maxHeight: 100),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[800] : Colors.grey[100],
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _messageController,
                focusNode: _messageFocusNode,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 16,
                ),
                decoration: InputDecoration(
                  hintText: _replyToMessage != null
                      ? 'Reply to message...'
                      : 'Share your thoughts...',
                  hintStyle: TextStyle(
                    color: isDark ? Colors.grey[500] : Colors.grey[600],
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (text) => sendMessage(text),
              ),
            ),
          ),

          SizedBox(width: 8),

          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                  colors: [theme.primaryColor, theme.primaryColor.withOpacity(0.8)]
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.primaryColor.withOpacity(0.3),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: Icon(Icons.send_rounded, color: Colors.white),
              onPressed: () => sendMessage(_messageController.text),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmojiPicker() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.5 : 0.1),
            blurRadius: 10,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[600] : Colors.grey[400],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Spacer(),
                Text(
                  'Emojis',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _isEmojiVisible = false),
                  child: Icon(
                    Icons.close,
                    color: isDark ? Colors.white : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: EmojiPickerWidget(
              onEmojiSelected: (emoji) {
                setState(() {
                  _messageController.text += emoji;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: isDark ? Colors.black : Colors.white,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: _isLoading
              ? Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [Color(0xFF1a1a2e), Colors.black]
                    : [theme.primaryColor.withOpacity(0.1), Colors.white],
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [theme.primaryColor, theme.primaryColor.withOpacity(0.8)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.primaryColor.withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    ),
                  ),
                  SizedBox(height: 24),
                  Text(
                    'Preparing your watch party...',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Loading video and connecting to friends',
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          )
              : _error != null
              ? Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [Color(0xFF1a1a2e), Colors.black]
                    : [theme.primaryColor.withOpacity(0.1), Colors.white],
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red.withOpacity(0.1),
                      border: Border.all(
                        color: Colors.red.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 50,
                    ),
                  ),
                  SizedBox(height: 24),
                  Text(
                    'Oops! Something went wrong',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _error = null;
                        _isLoading = true;
                      });
                      loadVideo();
                    },
                    icon: Icon(Icons.refresh),
                    label: Text('Try Again'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
              : Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark ? [
                  Color(0xFF1a1a2e),
                  Color(0xFF16213e),
                  Colors.black,
                ] : [
                  theme.primaryColor.withOpacity(0.05),
                  Colors.white,
                  Colors.grey[50]!,
                ],
              ),
            ),
            child: Column(
              children: [
                _buildHeader(),

                Expanded(
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          _buildVideoPlayer(),
                          SizedBox(height: 8),
                          _buildReactionBar(),
                          Expanded(child: SizedBox()),
                        ],
                      ),

                      // Chat overlay
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _buildChatSection(),
                      ),
                    ],
                  ),
                ),

                // Emoji picker overlay
                if (_isEmojiVisible && _isChatExpanded)
                  _buildEmojiPicker(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Helper class for reaction animations
class ReactionBubble {
  final String emoji;
  final double left;
  final AnimationController animationController;

  ReactionBubble({
    required this.emoji,
    required this.left,
    required this.animationController,
  });
}