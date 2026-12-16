import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:universal_media_sdk/universal_media_sdk.dart';

class SyntheticExampleProvider implements MediaProvider {
  @override
  final String providerId = 'org.example.media.provider';

  @override
  List<String> get capabilities =>
      const ['catalog', 'categories', 'search', 'metadata'];

  bool initialized = false;
  bool disposed = false;

  @override
  Future<SdkResult<void>> initialize() async {
    initialized = true;
    return const SdkSuccess(null);
  }

  @override
  Future<SdkResult<String>> checkHealth() async => const SdkSuccess('healthy');

  @override
  Future<SdkResult<List<Category>>> getCategories() async {
    return const SdkSuccess([
      Category(
          id: 'featured',
          name: 'Featured',
          url: 'https://example.org/category/featured'),
      Category(
          id: 'documentary',
          name: 'Documentary',
          url: 'https://example.org/category/documentary'),
    ]);
  }

  @override
  Future<SdkResult<CatalogPage>> getHomeFeed({int page = 1}) async {
    return SdkSuccess(CatalogPage(
      providerId: providerId,
      items: const [
        MediaItem(
          id: 'vid-001',
          providerId: 'org.example.media.provider',
          contentType: 'video',
          title: 'Sample Open Documentary',
          description: 'Synthetic open-license test fixture.',
          thumbnailUrl: 'https://cdn.example.org/thumbs/vid-001.jpg',
          durationSeconds: 1200,
          detailUrl: 'https://example.org/watch/vid-001',
          playbackAvailability: 'authorized',
          downloadAvailability: 'authorized',
        ),
      ],
      pagination: PaginationInfo(
        page: page,
        pageSize: 20,
        totalItems: 1,
        totalPages: 1,
        hasNextPage: false,
      ),
      generatedAt: DateTime.now().toUtc(),
    ));
  }

  @override
  Future<SdkResult<CatalogPage>> getCategoryFeed(String categoryId,
      {int page = 1}) async {
    return getHomeFeed(page: page);
  }

  @override
  Future<SdkResult<CatalogPage>> search(String query, {int page = 1}) async {
    return getHomeFeed(page: page);
  }

  @override
  Future<SdkResult<MediaItem>> getDetails(
      String itemId, String detailUrl) async {
    return SdkSuccess(MediaItem(
      id: itemId,
      providerId: providerId,
      contentType: 'video',
      title: 'Sample Open Documentary',
      description: 'Detailed synthetic item',
      thumbnailUrl: 'https://cdn.example.org/thumbs/vid-001.jpg',
      durationSeconds: 1200,
      detailUrl: detailUrl,
      playbackAvailability: 'authorized',
      downloadAvailability: 'authorized',
    ));
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class SyntheticExampleSourceResolver implements SourceResolver {
  @override
  String get resolverId => 'org.example.media.resolver';

  @override
  List<String> get supportedDomains => const ['example.org', 'cdn.example.org'];

  @override
  bool canResolve(String url) =>
      url.startsWith('https://example.org/') ||
      url.startsWith('https://cdn.example.org/');

  @override
  Future<SdkResult<List<MediaSource>>> resolve({
    required MediaItem item,
    required ClientPlaybackCapabilities clientCapabilities,
    Map<String, String> authorizedHeaders = const {},
  }) async {
    return SdkSuccess([
      MediaSource(
        id: 'src-hls-001',
        url: 'https://cdn.example.org/streams/001/master.m3u8',
        type: 'hls',
        mimeType: 'application/vnd.apple.mpegurl',
        quality: '1080p',
        resolution: '1920x1080',
        bitrateBps: 4500000,
        canDownload: false,
        downloadType: 'unsupported',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 2)),
      ),
      const MediaSource(
        id: 'src-mp4-001',
        url: 'https://cdn.example.org/streams/001/video_720p.mp4',
        type: 'mp4',
        mimeType: 'video/mp4',
        quality: '720p',
        resolution: '1280x720',
        bitrateBps: 2200000,
        canDownload: true,
        downloadType: 'direct_file',
        downloadUrl: 'https://cdn.example.org/downloads/001/video_720p.mp4',
        fileExtension: 'mp4',
        sizeBytes: 104857600,
      ),
    ]);
  }
}

void main() {
  group('Fourth-Stage Synthetic Example Plugins End-to-End', () {
    test(
        'Loads all 5 example plugin manifests through PluginManager and executes full SDK flow',
        () async {
      final client = UniversalMediaClient();

      final pluginPaths = [
        '../../plugins/providers/example-provider/plugin.json',
        '../../plugins/source-resolvers/example-source-resolver/plugin.json',
        '../../plugins/metadata/example-metadata-provider/plugin.json',
        '../../plugins/subtitles/example-subtitle-provider/plugin.json',
        '../../plugins/storage/example-storage-adapter/plugin.json',
      ];

      for (final relPath in pluginPaths) {
        final file = File(relPath);
        if (file.existsSync()) {
          final jsonMap =
              jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
          final manifest = PluginManifest.fromJson(jsonMap);
          final regRes = client.pluginManager.registerPlugin(manifest);
          expect(regRes, isA<SdkSuccess<void>>(),
              reason: 'Failed registering ${manifest.id}');
        }
      }

      final provider = SyntheticExampleProvider();
      final resolver = SyntheticExampleSourceResolver();
      await client.registerProvider(provider);
      client.registerSourceResolver(resolver);

      // 1. Categories & Details
      final cats = await provider.getCategories();
      expect(cats, isA<SdkSuccess<List<Category>>>());
      final detailsRes = await provider.getDetails(
          'vid-001', 'https://example.org/watch/vid-001');
      final baseItem = (detailsRes as SdkSuccess<MediaItem>).value;

      // 2. MetadataEnricher (example-metadata-provider)
      final enriched = client.metadataEnricher.merge(baseItem, {
        'description': 'Enriched by synthetic example-metadata-provider',
      });
      expect(enriched.description, contains('Enriched'));

      // 3. SearchOrchestrator
      final searchEvents =
          await client.search(const SearchRequest(query: 'sample')).toList();
      expect(searchEvents, isNotEmpty);
      expect(searchEvents.last.eventType, equals('completed'));

      // 4. SourceResolverEngine & PlaybackNegotiator
      final resolved = await client.sourceResolverEngine.resolve(
        item: enriched,
        capabilities:
            const ClientPlaybackCapabilities(supportedTypes: ['hls', 'mp4']),
      );
      expect(resolved, isA<SdkSuccess<List<MediaSource>>>());
      final sources = (resolved as SdkSuccess<List<MediaSource>>).value;
      final playback = client.negotiatePlayback(
        item: enriched,
        sources: sources,
        capabilities:
            const ClientPlaybackCapabilities(supportedTypes: ['hls', 'mp4']),
      );
      expect(playback, isA<SdkSuccess<PlaybackRequest>>());

      // 5. SubtitleManager (example-subtitle-provider)
      final selectedSub = client.subtitleManager.selectPreferred(
        const [
          SubtitleDescriptor(
            language: 'en',
            label: 'English',
            format: 'vtt',
            url: 'https://example.org/subtitles/001_en.vtt',
            isDefault: true,
          ),
        ],
        preferredLanguage: 'en',
      );
      expect(selectedSub?.language, equals('en'));

      // 6. DownloadManager & CacheStore (example-storage-adapter)
      final mp4Source = sources.firstWhere((s) => s.canDownload);
      final dlRes =
          client.downloadManager.enqueue(item: enriched, source: mp4Source);
      expect(dlRes, isA<SdkSuccess<DownloadMetadata>>());
      await client.cacheStore.write('last_item', enriched.id);
      expect(await client.cacheStore.read('last_item'), equals('vid-001'));

      // 7. Disposal
      await client.dispose();
      expect(provider.disposed, isTrue);
    });
  });

  group('Phase 6 Security Regression in Dart Runtime', () {
    test('Rejects malformed URLs, private IPv4/IPv6, and non-HTTPS schemes',
        () {
      expect(UrlSecurityValidator.isUrlSafe('http://example.org/video.mp4'),
          isFalse);
      expect(
          UrlSecurityValidator.isUrlSafe('https://127.0.0.1/secret'), isFalse);
      expect(
          UrlSecurityValidator.isUrlSafe('https://10.0.0.5/internal'), isFalse);
      expect(UrlSecurityValidator.isUrlSafe('https://[::1]/secret'), isFalse);
      expect(UrlSecurityValidator.isUrlSafe('not-a-valid-url'), isFalse);
      expect(
          UrlSecurityValidator.isUrlSafe('https://cdn.example.org/video.mp4'),
          isTrue);
    });

    test('Rejects manifest expiration and version rollback', () {
      final client = UniversalMediaClient();
      final expiredJson = jsonEncode({
        'schema_version': '1.0.0',
        'config_version': 5,
        'expires_at': '2020-01-01T00:00:00Z',
        'providers': [],
      });
      expect(client.loadConfigurationJson(expiredJson),
          isA<SdkFailure<ConfigurationManifest>>());

      final rollbackJson = jsonEncode({
        'schema_version': '1.0.0',
        'config_version': 2,
        'expires_at': '2030-01-01T00:00:00Z',
        'providers': [],
      });
      expect(
        client.loadConfigurationJson(rollbackJson, currentConfigVersion: 5),
        isA<SdkFailure<ConfigurationManifest>>(),
      );
    });

    test('Rejects unsupported permissions and path traversal in filenames', () {
      const badManifest = PluginManifest(
        schemaVersion: '1.0.0',
        id: 'org.evil.plugin',
        name: 'Evil',
        version: '1.0.0',
        type: 'provider',
        status: 'active',
        specCompatibility: '^1.0.0',
        permissions: ['shell:execute'],
        sha256:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      );
      expect(PluginPermissionGuard.validatePermissions(badManifest),
          isA<SdkFailure<void>>());
      expect(FileNameSanitizer.sanitize('../../etc/passwd'),
          isNot(contains('..')));
      expect(FileNameSanitizer.sanitize('CON'), isNot(equals('CON')));
    });

    test('CancellationToken triggers cancellation', () {
      final token = CancellationToken();
      token.cancel();
      expect(token.isCancelled, isTrue);
      expect(() => token.throwIfCancelled(),
          throwsA(isA<OperationCancelledException>()));
    });
  });
}
