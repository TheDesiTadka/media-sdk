import 'dart:convert';

import '../contracts/provider.dart';
import '../core/retry_policy.dart';
import '../models/error_object.dart';
import '../models/media_item.dart';
import '../network/sdk_http_client.dart';
import '../security/permission_guard.dart';
import '../security/url_security_validator.dart';
import 'declarative_extraction_engine.dart';
import 'domain_fallback_manager.dart';

/// Executes any declarative provider configuration (`config/*.json`) over an injected [SdkHttpClient]
/// in either Plugin Mode (registered in [ProviderEngine]) or Direct Mode ([DirectProviderClient]).
class DeclarativeMediaProvider implements MediaProvider {
  @override
  final String providerId;
  final Map<String, dynamic> providerConfig;
  final Map<String, dynamic> categoriesConfig;
  final Map<String, dynamic> searchConfig;
  final Map<String, dynamic> detailsConfig;
  final SdkHttpClient httpClient;
  final DeclarativeExtractionEngine extractor;
  final RetryPolicy retryPolicy;
  final DomainFallbackManager fallbackManager;

  bool _disposed = false;

  DeclarativeMediaProvider({
    required this.providerId,
    required this.providerConfig,
    this.categoriesConfig = const {},
    this.searchConfig = const {},
    this.detailsConfig = const {},
    required this.httpClient,
    this.extractor = const DeclarativeExtractionEngine(),
    RetryPolicy? retryPolicy,
    DomainFallbackManager? fallbackManager,
  })  : retryPolicy = retryPolicy ?? RetryPolicy(),
        fallbackManager = fallbackManager ?? DomainFallbackManager();

  @override
  List<String> get capabilities =>
      (providerConfig['capabilities'] as List<dynamic>?)?.cast<String>() ??
      const ['catalog', 'search', 'metadata'];

  List<String> get allowedDomains =>
      (providerConfig['allowed_domains'] as List<dynamic>?)?.cast<String>() ??
      const [];

  String get baseUrl => (providerConfig['base_url'] as String?) ?? '';

  @override
  Future<SdkResult<void>> initialize() async {
    if (!UrlSecurityValidator.isUrlSafe(baseUrl)) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.securityError,
        providerId: providerId,
        message: 'Provider base_url rejected by UrlSecurityValidator: $baseUrl',
      ));
    }
    if (!PluginPermissionGuard.isDomainAllowed(baseUrl, allowedDomains)) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.securityError,
        providerId: providerId,
        message: 'Provider base_url is not in allowed_domains.',
      ));
    }
    return const SdkSuccess(null);
  }

  Future<SdkResult<SdkHttpResponse>> _safeGet(String pathOrUrl) async {
    if (_disposed) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.providerUnavailable,
        providerId: providerId,
        message: 'Provider has been disposed.',
      ));
    }
    final primaryUrl = extractor.normalizeUrl(pathOrUrl, baseUrl);
    final parsedPrimary = Uri.tryParse(primaryUrl);
    final candidateUrls = <String>[
      primaryUrl,
      if (parsedPrimary != null)
        ...allowedDomains.map((d) => parsedPrimary.replace(host: d).toString()),
    ];
    final target = fallbackManager.selectHealthyBaseUrl(
      candidateUrls,
      approvedDomains: allowedDomains,
    );
    if (target == null) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.securityError,
        providerId: providerId,
        message: 'No healthy approved URL available for $pathOrUrl',
      ));
    }
    try {
      final resp = await retryPolicy.execute((attempt) async {
        final selected = fallbackManager.selectHealthyBaseUrl(
          candidateUrls,
          approvedDomains: allowedDomains,
        );
        final urlToFetch = selected ?? target;
        final r = await httpClient.get(urlToFetch);
        if ((r.statusCode == 429 || r.statusCode >= 500) &&
            attempt < retryPolicy.maxAttempts) {
          final host = Uri.tryParse(urlToFetch)?.host;
          if (host != null && host.isNotEmpty) {
            fallbackManager.markUnhealthy(host);
          }
          throw StateError('Transient HTTP ${r.statusCode} from $urlToFetch');
        }
        return r;
      });
      if (resp.statusCode >= 300 && resp.statusCode < 400) {
        final loc = resp.headers['location'] ?? resp.headers['Location'];
        if (loc == null ||
            !UrlSecurityValidator.isUrlSafe(loc) ||
            !PluginPermissionGuard.isDomainAllowed(loc, allowedDomains)) {
          return SdkFailure(SdkError(
            code: SdkErrorCode.securityError,
            providerId: providerId,
            message: 'Redirect destination blocked: $loc',
          ));
        }
      }
      if (resp.statusCode >= 400) {
        return SdkFailure(SdkError(
          code: resp.statusCode == 429
              ? SdkErrorCode.rateLimited
              : SdkErrorCode.networkError,
          providerId: providerId,
          httpStatus: resp.statusCode,
          message: 'HTTP ${resp.statusCode} from $target',
        ));
      }
      return SdkSuccess(resp);
    } catch (e) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.networkError,
        providerId: providerId,
        message: 'Request failed for $target: $e',
      ));
    }
  }

  @override
  Future<SdkResult<String>> checkHealth() async {
    final res = await _safeGet('/');
    return switch (res) {
      SdkSuccess() => const SdkSuccess('healthy'),
      SdkFailure(error: final e) => SdkFailure(e),
    };
  }

  @override
  Future<SdkResult<List<Category>>> getCategories() async {
    final ep = (categoriesConfig['endpoint'] as String?) ?? '/categories';
    final res = await _safeGet(ep);
    if (res is SdkFailure<SdkHttpResponse>) return SdkFailure(res.error);
    final body = (res as SdkSuccess<SdkHttpResponse>).value.body;
    try {
      final decoded = jsonDecode(body);
      final raw = extractor.extractJsonPath(decoded, r'$.categories');
      if (raw is List) {
        final cats = raw
            .whereType<Map<String, dynamic>>()
            .map((e) => Category.fromJson(e))
            .toList();
        return SdkSuccess(cats);
      }
      return const SdkSuccess([]);
    } catch (e) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.parsingError,
        providerId: providerId,
        message: 'Failed to parse categories: $e',
      ));
    }
  }

  @override
  Future<SdkResult<CatalogPage>> getHomeFeed({int page = 1}) async {
    final res = await _safeGet('/?page=$page');
    if (res is SdkFailure<SdkHttpResponse>) return SdkFailure(res.error);
    final body = (res as SdkSuccess<SdkHttpResponse>).value.body;
    return _parseFeedBody(body, page);
  }

  @override
  Future<SdkResult<CatalogPage>> getCategoryFeed(String categoryId,
          {int page = 1}) =>
      getHomeFeed(page: page);

  @override
  Future<SdkResult<CatalogPage>> search(String query, {int page = 1}) async {
    final ep = (searchConfig['endpoint'] as String?) ?? '/search';
    final qParam =
        (searchConfig['query_parameters'] as Map<String, dynamic>?)?['query'] ??
            'q';
    final pParam =
        (searchConfig['query_parameters'] as Map<String, dynamic>?)?['page'] ??
            'page';
    final path = '$ep?$qParam=${Uri.encodeQueryComponent(query)}&$pParam=$page';
    final res = await _safeGet(path);
    if (res is SdkFailure<SdkHttpResponse>) return SdkFailure(res.error);
    final body = (res as SdkSuccess<SdkHttpResponse>).value.body;
    final itemsPath = (searchConfig['response_mapping']
            as Map<String, dynamic>?)?['items'] as String? ??
        r'$.results';
    return _parseFeedBody(body, page, itemsPath: itemsPath);
  }

  SdkResult<CatalogPage> _parseFeedBody(String body, int page,
      {String itemsPath = r'$.items'}) {
    try {
      final trimmed = body.trimLeft();
      final items = trimmed.startsWith('{') || trimmed.startsWith('[')
          ? extractor.extractItemsFromJson(
              body: body,
              providerId: providerId,
              baseUrl: baseUrl,
              itemsPath: itemsPath,
            )
          : extractor.extractItemsFromHtml(
              html: body,
              providerId: providerId,
              baseUrl: baseUrl,
            );
      return SdkSuccess(CatalogPage(
        providerId: providerId,
        items: items,
        pagination: PaginationInfo(page: page, hasNextPage: false),
      ));
    } catch (e) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.parsingError,
        providerId: providerId,
        message: 'Feed parse error: $e',
      ));
    }
  }

  @override
  Future<SdkResult<MediaItem>> getDetails(
      String itemId, String detailUrl) async {
    final res = await _safeGet(detailUrl);
    if (res is SdkFailure<SdkHttpResponse>) return SdkFailure(res.error);
    final body = (res as SdkSuccess<SdkHttpResponse>).value.body;
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final title = (decoded['title'] as String?) ?? itemId;
      final thumb =
          (decoded['thumbnail_url'] ?? decoded['thumbnail'] ?? '').toString();
      return SdkSuccess(MediaItem(
        id: (decoded['id'] as String?) ?? itemId,
        providerId: providerId,
        contentType: (decoded['content_type'] as String?) ?? 'video',
        title: title,
        description: (decoded['description'] as String?) ?? '',
        thumbnailUrl:
            thumb.isNotEmpty ? extractor.normalizeUrl(thumb, baseUrl) : '',
        durationSeconds: decoded['duration_seconds'] as int?,
        detailUrl: detailUrl,
        playbackAvailability:
            (decoded['playback_availability'] as String?) ?? 'available',
      ));
    } catch (e) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.parsingError,
        providerId: providerId,
        message: 'Details parse error: $e',
      ));
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
  }
}
