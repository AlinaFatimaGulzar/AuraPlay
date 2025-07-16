import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:share_plus/share_plus.dart';
import 'models/media_item.dart';

class WatchNowScreen extends StatefulWidget {
  final MediaItem mediaItem;

  const WatchNowScreen({super.key, required this.mediaItem});

  @override
  State<WatchNowScreen> createState() => _WatchNowScreenState();
}

class _WatchNowScreenState extends State<WatchNowScreen> {
  late YoutubePlayerController _controller;
  String? _videoId;
  bool isLiked = false;
  bool isDisliked = false;

  @override
  void initState() {
    super.initState();
    _videoId = YoutubePlayerController.convertUrlToId(widget.mediaItem.videoUrl);
    if (_videoId != null && _videoId!.isNotEmpty) {
      _controller = YoutubePlayerController.fromVideoId(
        videoId: _videoId!,
        params: const YoutubePlayerParams(
          showFullscreenButton: true,
          showControls: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    if (_videoId != null) {
      _controller.close();
    }
    super.dispose();
  }

  void _shareVideo() {
    Share.share(widget.mediaItem.videoUrl, subject: 'Check out this video on AuraPlay!');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return YoutubePlayerScaffold(
      controller: _controller,
      builder: (context, player) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watch Now'),
            backgroundColor: theme.colorScheme.surface,
          ),
          body: Column(
            children: [
              if (_videoId != null && _videoId!.isNotEmpty)
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: player,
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
                    _buildIconButton(
                      activeIcon: Icons.thumb_up_alt,
                      inactiveIcon: Icons.thumb_up_off_alt,
                      isActive: isLiked,
                      onTap: () {
                        setState(() {
                          isLiked = !isLiked;
                          if (isLiked) isDisliked = false;
                        });
                      },
                      label: 'Like',
                    ),
                    _buildIconButton(
                      activeIcon: Icons.thumb_down_alt,
                      inactiveIcon: Icons.thumb_down_off_alt,
                      isActive: isDisliked,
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
                  padding: const EdgeInsets.all(16),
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
                      const SizedBox(height: 12),
                      Text(
                        widget.mediaItem.description,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onBackground.withOpacity(0.75),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  isActive ? activeIcon : inactiveIcon,
                  key: ValueKey<bool>(isActive),
                  color: isActive ? Colors.redAccent : Colors.grey[600],
                  size: 28,
                ),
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
