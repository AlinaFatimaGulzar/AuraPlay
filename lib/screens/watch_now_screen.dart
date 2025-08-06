import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'models/media_item.dart';

class WatchNowScreen extends StatefulWidget {
  final MediaItem mediaItem;

  const WatchNowScreen({super.key, required this.mediaItem});

  @override
  State<WatchNowScreen> createState() => _WatchNowScreenState();
}

class _WatchNowScreenState extends State<WatchNowScreen> {
  YoutubePlayerController? _controller;
  String? _videoId;
  bool isLiked = false;
  bool isDisliked = false;

  @override
  void initState() {
    super.initState();
    _videoId = YoutubePlayer.convertUrlToId(widget.mediaItem.videoUrl);
    if (_videoId != null && _videoId!.isNotEmpty) {
      _controller = YoutubePlayerController(
        initialVideoId: _videoId!,
        flags: const YoutubePlayerFlags(
          autoPlay: false,
          mute: false,
          enableCaption: true,
          useHybridComposition: true,
        ),
      );
    }

    // Restore status bar on screen open
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _controller?.dispose();

    // Restore system UI visibility
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _shareVideo() {
    Share.share(widget.mediaItem.videoUrl, subject: 'Check out this video on AuraPlay!');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        extendBodyBehindAppBar: false,
        appBar: AppBar(
          title: const Text('Now Playing'),
          backgroundColor: theme.colorScheme.surface,
          elevation: 0,
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (_controller != null)
                YoutubePlayerBuilder(
                  player: YoutubePlayer(
                    controller: _controller!,
                    showVideoProgressIndicator: true,
                    progressIndicatorColor: Colors.redAccent,
                    onReady: () {
                      // Fullscreen toggle safe
                      _controller!.addListener(() {
                        final isFullScreen = _controller!.value.isFullScreen;
                        if (isFullScreen) {
                          SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
                        } else {
                          SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
                        }
                      });
                    },
                  ),
                  builder: (context, player) => player,
                )
              else
                Container(
                  height: 200,
                  color: Colors.black12,
                  alignment: Alignment.center,
                  child: const Text(
                    'Invalid or missing video URL',
                    style: TextStyle(color: Colors.redAccent, fontSize: 16),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildHeartButton(
                      isActive: isLiked,
                      color: Colors.pinkAccent,
                      icon: Icons.favorite,
                      onTap: () {
                        setState(() {
                          isLiked = !isLiked;
                          if (isLiked) isDisliked = false;
                        });
                      },
                      label: 'Like',
                    ),
                    _buildHeartButton(
                      isActive: isDisliked,
                      color: Colors.blueAccent,
                      icon: Icons.heart_broken,
                      onTap: () {
                        setState(() {
                          isDisliked = !isDisliked;
                          if (isDisliked) isLiked = false;
                        });
                      },
                      label: 'Dislike',
                    ),
                    _buildIconButton(
                      activeIcon: Icons.share,
                      inactiveIcon: Icons.share,
                      isActive: false,
                      onTap: _shareVideo,
                      label: 'Share',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.mediaItem.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onBackground,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.mediaItem.description,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onBackground.withOpacity(0.75),
                          ),
                        ),
                        const SizedBox(height: 40),
                        Center(
                          child: Text(
                            "Thanks for watching on AuraPlay",
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeartButton({
    required bool isActive,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
    required String label,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: AnimatedScale(
            scale: isActive ? 1.3 : 1.0,
            duration: const Duration(milliseconds: 300),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? color.withOpacity(0.15) : Colors.transparent,
                boxShadow: isActive
                    ? [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ]
                    : [],
              ),
              child: Icon(
                icon,
                color: isActive ? color : Colors.grey[600],
                size: 28,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: isActive ? color : Colors.grey[600],
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
        )
      ],
    );
  }

  Widget _buildIconButton({
    required IconData activeIcon,
    required IconData inactiveIcon,
    required bool isActive,
    required VoidCallback onTap,
    required String label,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: AnimatedScale(
            scale: isActive ? 1.2 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? Colors.redAccent.withOpacity(0.15) : Colors.transparent,
                boxShadow: isActive
                    ? [
                  BoxShadow(
                    color: Colors.redAccent.withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ]
                    : [],
              ),
              child: Icon(
                isActive ? activeIcon : inactiveIcon,
                color: isActive ? Colors.redAccent : Colors.grey[600],
                size: 28,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.redAccent : Colors.grey[600],
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
        )
      ],
    );
  }
}
