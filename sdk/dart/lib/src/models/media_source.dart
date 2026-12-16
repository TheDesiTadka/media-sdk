class AudioTrackDescriptor {
  final String? id;
  final String language;
  final String label;
  final String? codec;
  final int? channels;
  final int? bitrateBps;
  final bool isDefault;

  const AudioTrackDescriptor({
    this.id,
    required this.language,
    required this.label,
    this.codec,
    this.channels,
    this.bitrateBps,
    this.isDefault = false,
  });

  factory AudioTrackDescriptor.fromJson(Map<String, dynamic> json) =>
      AudioTrackDescriptor(
        id: json['id'] as String?,
        language: json['language'] as String,
        label: json['label'] as String,
        codec: json['codec'] as String?,
        channels: json['channels'] as int?,
        bitrateBps: json['bitrate_bps'] as int?,
        isDefault: (json['is_default'] as bool?) ?? false,
      );
}

class SubtitleDescriptor {
  final String? id;
  final String url;
  final String language;
  final String label;
  final String format;
  final bool isDefault;
  final bool isForced;
  final Map<String, String> headersRequired;

  const SubtitleDescriptor({
    this.id,
    required this.url,
    required this.language,
    required this.label,
    required this.format,
    this.isDefault = false,
    this.isForced = false,
    this.headersRequired = const {},
  });

  factory SubtitleDescriptor.fromJson(Map<String, dynamic> json) =>
      SubtitleDescriptor(
        id: json['id'] as String?,
        url: json['url'] as String,
        language: json['language'] as String,
        label: (json['label'] as String?) ?? (json['language'] as String),
        format: json['format'] as String,
        isDefault: (json['is_default'] as bool?) ?? false,
        isForced: (json['is_forced'] as bool?) ?? false,
        headersRequired: (json['headers_required'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v.toString())) ??
            const {},
      );
}

class DrmDeclaration {
  final String system;
  final String? licenseUrl;
  final Map<String, String> licenseHeaders;

  const DrmDeclaration({
    required this.system,
    this.licenseUrl,
    this.licenseHeaders = const {},
  });

  factory DrmDeclaration.fromJson(Map<String, dynamic> json) => DrmDeclaration(
        system: json['system'] as String,
        licenseUrl: json['license_url'] as String?,
        licenseHeaders: (json['license_headers'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v.toString())) ??
            const {},
      );
}

class MediaSource {
  final String? id;
  final String url;
  final String type;
  final String mimeType;
  final String quality;
  final String? resolution;
  final int? bitrateBps;
  final Map<String, String> headersRequired;
  final DateTime? expiresAt;
  final bool canPlay;
  final bool canDownload;
  final String downloadType;
  final String? downloadUrl;
  final String fileExtension;
  final int? sizeBytes;
  final List<AudioTrackDescriptor> audioTracks;
  final List<SubtitleDescriptor> subtitles;
  final DrmDeclaration? drm;

  const MediaSource({
    this.id,
    required this.url,
    required this.type,
    required this.mimeType,
    this.quality = 'auto',
    this.resolution,
    this.bitrateBps,
    this.headersRequired = const {},
    this.expiresAt,
    this.canPlay = true,
    this.canDownload = false,
    this.downloadType = 'unsupported',
    this.downloadUrl,
    this.fileExtension = 'mp4',
    this.sizeBytes,
    this.audioTracks = const [],
    this.subtitles = const [],
    this.drm,
  });

  bool isExpired([DateTime? now]) {
    if (expiresAt == null) return false;
    return !expiresAt!.isAfter(now ?? DateTime.now().toUtc());
  }

  factory MediaSource.fromJson(Map<String, dynamic> json) => MediaSource(
        id: json['id'] as String?,
        url: json['url'] as String,
        type: json['type'] as String,
        mimeType: json['mime_type'] as String,
        quality: (json['quality'] as String?) ?? 'auto',
        resolution: json['resolution'] as String?,
        bitrateBps: json['bitrate_bps'] as int?,
        headersRequired: (json['headers_required'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v.toString())) ??
            const {},
        expiresAt: json['expires_at'] != null
            ? DateTime.parse(json['expires_at'] as String)
            : null,
        canPlay: (json['can_play'] as bool?) ?? true,
        canDownload: (json['can_download'] as bool?) ?? false,
        downloadType: (json['download_type'] as String?) ?? 'unsupported',
        downloadUrl: json['download_url'] as String?,
        fileExtension: (json['file_extension'] as String?) ?? 'mp4',
        sizeBytes: json['size_bytes'] as int?,
        audioTracks: (json['audio_tracks'] as List<dynamic>?)
                ?.map((e) =>
                    AudioTrackDescriptor.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        subtitles: (json['subtitles'] as List<dynamic>?)
                ?.map((e) =>
                    SubtitleDescriptor.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        drm: json['drm'] != null
            ? DrmDeclaration.fromJson(json['drm'] as Map<String, dynamic>)
            : null,
      );
}
