import '../models/download_metadata.dart';
import '../models/error_object.dart';
import '../models/media_item.dart';
import '../models/media_source.dart';
import '../security/filename_sanitizer.dart';
import '../security/url_security_validator.dart';

class DownloadManager {
  final Map<String, DownloadMetadata> _downloads = {};

  SdkResult<DownloadMetadata> enqueue({
    required MediaItem item,
    required MediaSource source,
  }) {
    if (item.downloadAvailability != 'authorized' || !source.canDownload) {
      return const SdkFailure(SdkError(
        code: SdkErrorCode.unsupportedCapability,
        message: 'Download is not authorized for this item or source.',
      ));
    }
    if (!UrlSecurityValidator.isUrlSafe(source.url)) {
      return const SdkFailure(SdkError(
        code: SdkErrorCode.securityError,
        message: 'Download URL failed security validation.',
      ));
    }
    final safeName =
        '${FileNameSanitizer.sanitize(item.title)}_${FileNameSanitizer.sanitize(item.id)}.mp4';
    final record = DownloadMetadata(
      id: 'dl-${item.id}',
      contentId: item.id,
      providerId: item.providerId,
      title: item.title,
      sanitizedFilename: safeName,
      mediaUrl: source.url,
      downloadType: source.downloadType,
      status: 'queued',
    );
    _downloads[record.id] = record;
    return SdkSuccess(record);
  }

  DownloadMetadata? getDownload(String id) => _downloads[id];
}
