import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class VideoPlayerPage extends StatefulWidget {
  final String videoUrl;
  final String title;

  const VideoPlayerPage({super.key, required this.videoUrl, required this.title});

  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  InAppWebViewController? _webViewController;
  double _progress = 0;

  // Helper to convert youtube.com/watch?v= or youtu.be/ URLs to embed URLs
  String _getYouTubeEmbedUrl(String url) {
    try {
      final uri = Uri.parse(url);
      String? videoId;
      if (uri.host.contains('youtube.com')) {
        videoId = uri.queryParameters['v'];
      } else if (uri.host.contains('youtu.be')) {
        videoId = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      }

      if (videoId != null && videoId.isNotEmpty) {
        // Autoplay and playsinline are important for a seamless experience
        return 'https://www.youtube.com/embed/$videoId?autoplay=1&playsinline=1';
      }
    } catch (e) {
      // Return original url if parsing fails
      return url;
    }
    // Fallback if no valid ID was found
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final embedUrl = _getYouTubeEmbedUrl(widget.videoUrl);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: Column(
        children: [
          if (_progress < 1.0) LinearProgressIndicator(value: _progress),
          Expanded(
            child: InAppWebView(
              initialUrlRequest: URLRequest(
                url: WebUri(embedUrl),
                headers: {
                  'Origin': 'https://www.youtube.com',
                  'Referer': 'https://www.youtube.com/',
                },
              ),
              initialOptions: InAppWebViewGroupOptions(
                crossPlatform: InAppWebViewOptions(
                  mediaPlaybackRequiresUserGesture: false,
                ),
                android: AndroidInAppWebViewOptions(
                  useHybridComposition: true,
                ),
                ios: IOSInAppWebViewOptions(),
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;
              },
              onLoadStart: (controller, url) {
                // Handle page loading started
              },
              onLoadStop: (controller, url) {
                // Handle page loading finished
              },
              onProgressChanged: (controller, progress) {
                setState(() {
                  _progress = progress / 100;
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}
