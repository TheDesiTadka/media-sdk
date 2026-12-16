class DownloadMetadata {
  final String id;
  final String contentId;
  final String providerId;
  final String title;
  final String sanitizedFilename;
  final String mediaUrl;
  final String downloadType;
  final String status;
  final int progressPercent;

  const DownloadMetadata({
    required this.id,
    required this.contentId,
    required this.providerId,
    required this.title,
    required this.sanitizedFilename,
    required this.mediaUrl,
    required this.downloadType,
    required this.status,
    this.progressPercent = 0,
  });
}
