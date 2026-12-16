import 'package:test/test.dart';
import 'package:universal_media_sdk/universal_media_sdk.dart';

class _FailingProvider implements MediaProvider {
  @override
  String get providerId => 'org.example.failing';

  @override
  List<String> get capabilities => const ['search'];

  @override
  Future<SdkResult<void>> initialize() async => const SdkSuccess(null);

  @override
  Future<SdkResult<String>> checkHealth() async => const SdkFailure(
      SdkError(code: SdkErrorCode.providerUnavailable, message: 'Down'));

  @override
  Future<SdkResult<List<Category>>> getCategories() async =>
      const SdkSuccess([]);

  @override
  Future<SdkResult<CatalogPage>> getHomeFeed({int page = 1}) async =>
      const SdkFailure(
          SdkError(code: SdkErrorCode.networkError, message: 'Timeout'));

  @override
  Future<SdkResult<CatalogPage>> getCategoryFeed(String categoryId,
          {int page = 1}) async =>
      getHomeFeed(page: page);

  @override
  Future<SdkResult<CatalogPage>> search(String query, {int page = 1}) async =>
      const SdkFailure(SdkError(
          code: SdkErrorCode.networkError, message: 'Provider failed'));

  @override
  Future<SdkResult<MediaItem>> getDetails(
          String itemId, String detailUrl) async =>
      const SdkFailure(
          SdkError(code: SdkErrorCode.notFound, message: 'Missing'));

  @override
  Future<void> dispose() async {}
}

class _HealthyProvider implements MediaProvider {
  @override
  String get providerId => 'org.example.healthy';

  @override
  List<String> get capabilities => const ['search'];

  @override
  Future<SdkResult<void>> initialize() async => const SdkSuccess(null);

  @override
  Future<SdkResult<String>> checkHealth() async => const SdkSuccess('healthy');

  @override
  Future<SdkResult<List<Category>>> getCategories() async =>
      const SdkSuccess([]);

  @override
  Future<SdkResult<CatalogPage>> getHomeFeed({int page = 1}) async =>
      const SdkSuccess(CatalogPage(
        providerId: 'org.example.healthy',
        items: [
          MediaItem(
            id: 'h-1',
            providerId: 'org.example.healthy',
            title: 'Healthy Result',
            detailUrl: 'https://example.org/h-1',
          ),
        ],
        pagination: PaginationInfo(page: 1, hasNextPage: false),
      ));

  @override
  Future<SdkResult<CatalogPage>> getCategoryFeed(String categoryId,
          {int page = 1}) async =>
      getHomeFeed(page: page);

  @override
  Future<SdkResult<CatalogPage>> search(String query, {int page = 1}) async =>
      getHomeFeed(page: page);

  @override
  Future<SdkResult<MediaItem>> getDetails(
          String itemId, String detailUrl) async =>
      const SdkSuccess(MediaItem(
        id: 'h-1',
        providerId: 'org.example.healthy',
        title: 'Healthy Result',
        detailUrl: 'https://example.org/h-1',
      ));

  @override
  Future<void> dispose() async {}
}

void main() {
  group('Model JSON Round-Trips', () {
    test('MediaItem and SdkError survive toJson -> fromJson round-trip', () {
      const item = MediaItem(
        id: 'rt-1',
        providerId: 'org.example.media.provider',
        title: 'Round Trip Video',
        description: 'Desc',
        thumbnailUrl: 'https://cdn.example.org/thumb.jpg',
        durationSeconds: 320,
        detailUrl: 'https://example.org/watch/rt-1',
      );
      final decodedItem = MediaItem.fromJson(item.toJson());
      expect(decodedItem.id, equals(item.id));
      expect(decodedItem.providerId, equals(item.providerId));
      expect(decodedItem.durationSeconds, equals(320));

      const err = SdkError(
        code: SdkErrorCode.rateLimited,
        message: 'Too many requests',
        providerId: 'org.example.media.provider',
        retryable: true,
        retryAfterSeconds: 30,
      );
      final decodedErr = SdkError.fromJson(err.toJson());
      expect(decodedErr.code, equals(SdkErrorCode.rateLimited));
      expect(decodedErr.retryAfterSeconds, equals(30));
    });
  });

  group('Fallback, Retry & Cache Resilience', () {
    test(
        'DomainFallbackManager skips unhealthy/disallowed mirrors and respects cooldown',
        () {
      final fb =
          DomainFallbackManager(defaultCooldown: const Duration(minutes: 2));
      final now = DateTime.utc(2026, 12, 16, 12, 0, 0);
      fb.markUnhealthy('primary.example.org', now: now);

      final selected = fb.selectHealthyBaseUrl(
        [
          'http://insecure.example.org',
          'https://127.0.0.1/ssrf',
          'https://evil.other.org',
          'https://primary.example.org',
          'https://mirror.example.org',
        ],
        approvedDomains: const ['example.org'],
        now: now.add(const Duration(seconds: 30)),
      );
      expect(selected, equals('https://mirror.example.org'));
      expect(
          fb.isInCooldown('primary.example.org',
              now: now.add(const Duration(minutes: 3))),
          isFalse);
    });

    test(
        'RetryPolicy retries transient failures and succeeds within maxAttempts',
        () async {
      final policy =
          RetryPolicy(maxAttempts: 3, initialDelay: Duration(milliseconds: 1));
      var attempts = 0;
      final val = await policy.execute((attempt) async {
        attempts = attempt;
        if (attempt < 2) {
          throw StateError('transient');
        }
        return 'ok';
      });
      expect(val, equals('ok'));
      expect(attempts, equals(2));
    });

    test('InMemoryCacheStore expires entries after TTL', () async {
      final cache = InMemoryCacheStore();
      await cache.write('k1', 'v1', ttl: const Duration(milliseconds: 5));
      await Future<void>.delayed(const Duration(milliseconds: 25));
      expect(await cache.read('k1'), isNull);
    });

    test('SearchOrchestrator isolates failing provider from healthy provider',
        () async {
      final client = UniversalMediaClient();
      await client.registerProvider(_FailingProvider());
      await client.registerProvider(_HealthyProvider());

      final events =
          await client.search(const SearchRequest(query: 'test')).toList();
      final items = events.expand((e) => e.items).toList();
      expect(items.length, equals(1));
      expect(items.first.id, equals('h-1'));
      expect(events.any((e) => e.eventType == 'provider_error'), isTrue);
      expect(events.last.eventType, equals('completed'));
    });

    test('PluginRegistry rejects duplicate plugin IDs', () {
      final reg = PluginRegistry();
      const m = PluginManifest(
        schemaVersion: '1.0.0',
        id: 'org.example.dup',
        name: 'Dup',
        version: '1.0.0',
        type: 'provider',
        status: 'active',
        specCompatibility: '^1.0.0',
        permissions: [],
        sha256:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      );
      expect(reg.register(m), isA<SdkSuccess<void>>());
      expect(reg.register(m), isA<SdkFailure<void>>());
    });
  });

  group('PluginLoader & DeclarativeExtractionEngine', () {
    test(
        'PluginLoader loads example-provider bundle and DeclarativeMediaProvider extracts feeds',
        () async {
      final client = UniversalMediaClient();
      final bundleRes = client.pluginLoader
          .loadFromDirectory('../../plugins/providers/example-provider');
      expect(bundleRes, isA<SdkSuccess<LoadedPluginBundle>>());
      final bundle = (bundleRes as SdkSuccess<LoadedPluginBundle>).value;

      final extractor = const DeclarativeExtractionEngine();
      expect(extractor.parseDurationSeconds('04:30'), equals(270));
      expect(extractor.isValidThumbnailMime('image/jpeg'), isTrue);
      expect(extractor.isValidThumbnailMime('text/html'), isFalse);

      final htmlItems = extractor.extractItemsFromHtml(
        html:
            '<div class="card"><a href="/watch/1"><img src="/t.jpg"/>Demo Title</a></div>',
        providerId: bundle.manifest.id,
        baseUrl: 'https://example.org',
      );
      expect(htmlItems.length, equals(1));
      expect(htmlItems.first.detailUrl, equals('https://example.org/watch/1'));
      expect(htmlItems.first.thumbnailUrl, equals('https://example.org/t.jpg'));
    });
  });
}
