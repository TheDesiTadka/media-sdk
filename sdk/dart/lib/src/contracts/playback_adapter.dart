import '../models/error_object.dart';
import '../models/playback_request.dart';

abstract interface class PlaybackAdapter {
  String get targetRuntime;
  ClientPlaybackCapabilities get capabilities;

  Future<SdkResult<void>> prepare(PlaybackRequest request);
  Future<SdkResult<void>> play();
  Future<SdkResult<void>> pause();
  Future<void> dispose();
}
