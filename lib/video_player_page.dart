import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'dart:developer' as developer;

class VideoPlayerPage extends StatefulWidget {
  final String videoUrl;
  final String title;

  const VideoPlayerPage({super.key, required this.videoUrl, required this.title});

  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  late final YoutubePlayerController _controller;
  bool _isPlayerReady = false;

  @override
  void initState() {
    super.initState();
    final videoId = YoutubePlayer.convertUrlToId(widget.videoUrl);

    if (videoId != null) {
      _controller = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: false, // We will control playback manually
          mute: false,
        ),
      )..addListener(_playerListener);
    } else {
      // Handle invalid URL by creating a controller that won't play
      _controller = YoutubePlayerController(initialVideoId: '');
    }
  }

  void _playerListener() {
    if (_isPlayerReady && mounted && !_controller.value.isFullScreen) {
      if (_controller.value.errorCode != null) {
        developer.log(
          'YouTube Player Error',
          name: 'youtube_player.error',
          error: 'Error Code: ${_controller.value.errorCode}',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('YouTube Player Error: ${_controller.value.errorCode}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final videoId = YoutubePlayer.convertUrlToId(widget.videoUrl);
    if (videoId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: const Center(child: Text('Invalid YouTube URL provided.')),
      );
    }

    return YoutubePlayerBuilder(
      player: YoutubePlayer(
        controller: _controller,
        showVideoProgressIndicator: true,
        progressIndicatorColor: Colors.amber,
        onReady: () {
          developer.log('Player is ready.');
          setState(() {
            _isPlayerReady = true;
          });
          _controller.play(); // Start playing once the player is ready
        },
        onEnded: (data) {
          developer.log('Video has ended.');
        },
      ),
      builder: (context, player) {
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.title),
          ),
          body: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              player,
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_playerListener);
    _controller.dispose();
    super.dispose();
  }
}
