import 'media_item.dart';

class Playlist {
  final String id;
  final String title;
  final String sourceType;
  final String? providerId;
  final List<MediaItem> items;
  final int currentIndex;
  final bool shuffle;
  final String repeatMode;

  const Playlist({
    required this.id,
    this.title = '',
    required this.sourceType,
    this.providerId,
    required this.items,
    this.currentIndex = 0,
    this.shuffle = false,
    this.repeatMode = 'none',
  });

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? '',
        sourceType: json['source_type'] as String,
        providerId: json['provider_id'] as String?,
        items: (json['items'] as List<dynamic>)
            .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        currentIndex: (json['current_index'] as int?) ?? 0,
        shuffle: (json['shuffle'] as bool?) ?? false,
        repeatMode: (json['repeat_mode'] as String?) ?? 'none',
      );
}
