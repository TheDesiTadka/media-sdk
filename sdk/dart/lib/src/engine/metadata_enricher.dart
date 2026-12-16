import '../models/media_item.dart';

class MetadataEnricher {
  MediaItem merge(MediaItem base, Map<String, dynamic> enrichment) {
    return MediaItem(
      id: base.id,
      providerId: base.providerId,
      contentType: base.contentType,
      title: (enrichment['title'] as String?) ?? base.title,
      description: (enrichment['description'] as String?) ?? base.description,
      thumbnailUrl:
          (enrichment['thumbnail_url'] as String?) ?? base.thumbnailUrl,
      durationSeconds:
          (enrichment['duration_seconds'] as int?) ?? base.durationSeconds,
      detailUrl: base.detailUrl,
      playbackAvailability: base.playbackAvailability,
      downloadAvailability: base.downloadAvailability,
      extensions: base.extensions,
    );
  }
}
