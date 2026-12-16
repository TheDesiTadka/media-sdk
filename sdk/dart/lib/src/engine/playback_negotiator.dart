import '../models/error_object.dart';
import '../models/media_item.dart';
import '../models/media_source.dart';
import '../models/playback_request.dart';
import '../security/url_security_validator.dart';

class PlaybackNegotiator {
  SdkResult<PlaybackRequest> negotiate({
    required MediaItem item,
    required List<MediaSource> sources,
    required ClientPlaybackCapabilities capabilities,
    String? preferredAudioLanguage,
    String? preferredSubtitleLanguage,
  }) {
    for (final src in sources) {
      if (!UrlSecurityValidator.isUrlSafe(src.url)) continue;
      if (src.isExpired()) continue;
      if (!capabilities.isCompatibleWith(src)) continue;
      return SdkSuccess(PlaybackRequest(
        mediaItemId: item.id,
        providerId: item.providerId,
        source: src,
        clientCapabilities: capabilities,
      ));
    }
    return const SdkFailure(SdkError(
      code: SdkErrorCode.unsupportedCapability,
      message:
          'No compatible, non-expired, safe MediaSource matched client capabilities.',
    ));
  }
}
