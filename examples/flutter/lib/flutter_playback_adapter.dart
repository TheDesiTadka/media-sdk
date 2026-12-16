import 'package:universal_media_sdk/universal_media_sdk.dart';

/// Sample Flutter PlaybackAdapter bridging SDK PlaybackRequest to a Flutter player controller.
class FlutterVideoPlayerAdapter implements PlaybackAdapter {
  @override
  String get targetRuntime => 'flutter_video_player';

  @override
  ClientPlaybackCapabilities get capabilities => const ClientPlaybackCapabilities(
        supportedTypes: ['hls', 'progressive_mp4', 'audio'],
        supportedDrm: ['none'],
        maxResolution: '1080p',
      );

  PlaybackRequest? _activeRequest;
  bool _isPlaying = false;

  PlaybackRequest? get activeRequest => _activeRequest;
  bool get isPlaying => _isPlaying;

  @override
  Future<SdkResult<void>> prepare(PlaybackRequest request) async {
    if (!capabilities.isCompatibleWith(request.source)) {
      return const SdkFailure(SdkError(
        code: SdkErrorCode.unsupportedCapability,
        message: 'Source is incompatible with FlutterVideoPlayerAdapter.',
      ));
    }
    _activeRequest = request;
    return const SdkSuccess(null);
  }

  @override
  Future<SdkResult<void>> play() async {
    _isPlaying = true;
    return const SdkSuccess(null);
  }

  @override
  Future<SdkResult<void>> pause() async {
    _isPlaying = false;
    return const SdkSuccess(null);
  }

  @override
  Future<void> dispose() async {
    _activeRequest = null;
    _isPlaying = false;
  }
}
