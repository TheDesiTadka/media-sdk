import 'error_object.dart';
import 'media_item.dart';

class SearchRequest {
  final String query;
  final List<String>? providerIds;
  final List<String>? contentTypes;
  final List<String>? languages;
  final List<String>? qualities;
  final int page;
  final int pageSize;
  final String mode;
  final int timeoutMs;

  const SearchRequest({
    required this.query,
    this.providerIds,
    this.contentTypes,
    this.languages,
    this.qualities,
    this.page = 1,
    this.pageSize = 20,
    this.mode = 'progressive',
    this.timeoutMs = 15000,
  });
}

class SearchProgress {
  final int completedProviders;
  final int totalProviders;
  final int totalItemsFound;
  const SearchProgress({
    required this.completedProviders,
    required this.totalProviders,
    this.totalItemsFound = 0,
  });
}

class SearchResponse {
  final String mode;
  final String
      eventType; // provider_result, provider_error, progress, completed
  final String? providerId;
  final String? providerName;
  final List<MediaItem> items;
  final PaginationInfo? pagination;
  final SearchProgress? progress;
  final SdkError? error;

  const SearchResponse({
    required this.mode,
    required this.eventType,
    this.providerId,
    this.providerName,
    this.items = const [],
    this.pagination,
    this.progress,
    this.error,
  });
}
