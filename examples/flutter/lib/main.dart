import 'package:flutter/material.dart';
import 'package:universal_media_sdk/universal_media_sdk.dart';
import 'flutter_playback_adapter.dart';

void main() {
  runApp(const MediaSdkDemoApp());
}

class MediaSdkDemoApp extends StatefulWidget {
  const MediaSdkDemoApp({super.key});

  @override
  State<MediaSdkDemoApp> createState() => _MediaSdkDemoAppState();
}

class _MediaSdkDemoAppState extends State<MediaSdkDemoApp> {
  late final UniversalMediaClient _client;
  late final FlutterVideoPlayerAdapter _playbackAdapter;
  final List<Category> _categories = [];
  final List<MediaItem> _items = [];
  String _status = 'Initializing SDK...';

  @override
  void initState() {
    super.initState();
    _client = UniversalMediaClient();
    _playbackAdapter = FlutterVideoPlayerAdapter();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // 1. Register provider & load categories/search via UniversalMediaClient
    // 2. Fetch details & resolve authorized MediaSource
    // 3. Negotiate playback via _client.negotiatePlayback(...) and _playbackAdapter.prepare(...)
    setState(() => _status = 'SDK ready (${_categories.length} categories, ${_items.length} items)');
  }

  @override
  void dispose() {
    _playbackAdapter.dispose();
    _client.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Universal Media SDK Demo')),
        body: Center(child: Text(_status)),
      ),
    );
  }
}
