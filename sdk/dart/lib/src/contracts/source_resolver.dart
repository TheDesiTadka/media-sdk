import '../models/error_object.dart';
import '../models/media_item.dart';
import '../models/media_source.dart';
import '../models/playback_request.dart';

abstract interface class SourceResolver {
  String get resolverId;
  List<String> get supportedDomains;

  bool canResolve(String url);

  Future<SdkResult<List<MediaSource>>> resolve({
    required MediaItem item,
    required ClientPlaybackCapabilities clientCapabilities,
    Map<String, String> authorizedHeaders = const {},
  });
}
