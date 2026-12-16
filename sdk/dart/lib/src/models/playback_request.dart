import 'media_source.dart';

class ClientPlaybackCapabilities {
  final List<String> supportedTypes;
  final List<String> supportedDrm;
  final String? maxResolution;

  const ClientPlaybackCapabilities({
    required this.supportedTypes,
    this.supportedDrm = const ['none'],
    this.maxResolution,
  });

  bool isCompatibleWith(MediaSource source) {
    if (!source.canPlay) return false;
    if (!supportedTypes.contains(source.type)) return false;
    final drmSys = source.drm?.system ?? 'none';
    if (drmSys != 'none' && !supportedDrm.contains(drmSys)) return false;
    return true;
  }
}

class PlaybackRequest {
  final String mediaItemId;
  final String providerId;
  final MediaSource source;
  final ClientPlaybackCapabilities clientCapabilities;
  final int startPositionMs;
  final double playbackSpeed;

  const PlaybackRequest({
    required this.mediaItemId,
    required this.providerId,
    required this.source,
    required this.clientCapabilities,
    this.startPositionMs = 0,
    this.playbackSpeed = 1.0,
  });
}
