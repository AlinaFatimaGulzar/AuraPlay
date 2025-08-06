import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class OfflineVideoPlayer extends StatefulWidget {
  final String filePath;

  const OfflineVideoPlayer({super.key, required this.filePath});

  @override
  State<OfflineVideoPlayer> createState() => _OfflineVideoPlayerState();
}

class _OfflineVideoPlayerState extends State<OfflineVideoPlayer> {
  VideoPlayerController? _controller; // ✅ Nullable and safe
  bool _isPlaying = false;
  bool _fileExists = true;
  bool _isFullScreen = false;
  double _playbackSpeed = 1.0;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    final file = File(widget.filePath);

    if (await file.exists()) {
      try {
        final controller = VideoPlayerController.file(file);
        await controller.initialize();

        final duration = controller.value.duration;
        if (duration.inSeconds > 10) {
          controller.seekTo(const Duration(seconds: 1));
        }

        controller.setLooping(false);
        controller.setPlaybackSpeed(_playbackSpeed);
        controller.play();

        if (!mounted) return;

        setState(() {
          _controller = controller;
          _isPlaying = true;
        });
      } catch (e) {
        print("❌ Video initialization failed: $e");
        setState(() {
          _fileExists = false;
        });
      }
    } else {
      print("❌ Video file does not exist: ${widget.filePath}");
      setState(() {
        _fileExists = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose(); // ✅ Safe dispose
    super.dispose();
  }

  void _toggleFullScreen() {
    setState(() => _isFullScreen = !_isFullScreen);
  }

  void _changeSpeed() {
    if (_controller != null) {
      setState(() {
        if (_playbackSpeed == 1.0) {
          _playbackSpeed = 1.5;
        } else if (_playbackSpeed == 1.5) {
          _playbackSpeed = 2.0;
        } else {
          _playbackSpeed = 1.0;
        }
        _controller!.setPlaybackSpeed(_playbackSpeed);
      });
    }
  }

  void _skipForward() {
    if (_controller != null) {
      final newPosition =
          _controller!.value.position + const Duration(seconds: 10);
      _controller!.seekTo(newPosition);
    }
  }

  void _skipBackward() {
    if (_controller != null) {
      final newPosition =
          _controller!.value.position - const Duration(seconds: 10);
      _controller!.seekTo(newPosition >= Duration.zero ? newPosition : Duration.zero);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: _isFullScreen
          ? null
          : AppBar(
        backgroundColor: Colors.black.withOpacity(0.5),
        elevation: 0,
        title: const Text("Now Playing"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: !_fileExists
          ? const Center(
        child: Text(
          'Video file not found.',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
      )
          : _controller != null && _controller!.value.isInitialized
          ? Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: _controller!.value.aspectRatio,
              child: VideoPlayer(_controller!),
            ),
          ),
          Positioned(
            bottom: 70,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildControlButton(Icons.replay_10, _skipBackward),
                _buildPlayPauseButton(),
                _buildControlButton(Icons.forward_10, _skipForward),
              ],
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              VideoProgressIndicator(
                _controller!,
                allowScrubbing: true,
                colors: VideoProgressColors(
                  playedColor: Colors.deepPurpleAccent,
                  backgroundColor: Colors.white24,
                  bufferedColor: Colors.white38,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20.0, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildIconText(
                        Icons.speed, "${_playbackSpeed}x", _changeSpeed),
                    _buildIconText(
                      _isFullScreen
                          ? Icons.fullscreen_exit
                          : Icons.fullscreen,
                      _isFullScreen
                          ? "Exit Fullscreen"
                          : "Fullscreen",
                      _toggleFullScreen,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      )
          : const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildControlButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: CircleAvatar(
        backgroundColor: Colors.white.withOpacity(0.2),
        radius: 26,
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildPlayPauseButton() {
    return GestureDetector(
      onTap: () {
        if (_controller != null && _controller!.value.isInitialized) {
          setState(() {
            if (_controller!.value.isPlaying) {
              _controller!.pause();
              _isPlaying = false;
            } else {
              _controller!.play();
              _isPlaying = true;
            }
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: _isPlaying
                ? [Colors.blueAccent, Colors.purpleAccent]
                : [Colors.pinkAccent, Colors.orangeAccent],
          ),
          boxShadow: [
            BoxShadow(
              color: _isPlaying
                  ? Colors.purpleAccent.withOpacity(0.6)
                  : Colors.orangeAccent.withOpacity(0.6),
              blurRadius: 20,
              spreadRadius: 3,
            ),
          ],
        ),
        child: Icon(
          _isPlaying ? Icons.pause : Icons.play_arrow,
          color: Colors.white,
          size: 40,
        ),
      ),
    );
  }

  Widget _buildIconText(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: Colors.white70),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}
