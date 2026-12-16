import 'dart:convert';

import 'package:test/test.dart';
import 'package:universal_media_sdk/universal_media_sdk.dart';

class _PipelineMockHttpClient implements SdkHttpClient {
  int homeCalls = 0;

  @override
  Future<SdkHttpResponse> get(
    String url, {
    Map<String, String> headers = const {},
    int timeoutMs = 15000,
  }) async {
    if (url.contains('/?page=')) {
      homeCalls++;
      if (homeCalls == 1) {
        return const SdkHttpResponse(
            statusCode: 503, body: 'Temporary Unavailable');
      }
      return SdkHttpResponse(
        statusCode: 200,
        body: jsonEncode({
          'items': [
            {
              'id': 'e2e-1',
              'title': 'End-to-End Video',
              'detail_url': 'https://example.org/watch/e2e-1',
              'thumbnail_url': 'https://cdn.example.org/thumbs/e2e-1.jpg',
              'duration_seconds': 600,
            }
          ]
        }),
      );
    }
    if (url.contains('/search')) {
      return SdkHttpResponse(
        statusCode: 200,
        body: jsonEncode({
          'results': [
            {
              'id': 'e2e-1',
              'title': 'End-to-End Video',
              'url': 'https://example.org/watch/e2e-1',
            }
          ]
        }),
      );
    }
    if (url.contains('/watch/e2e-1')) {
      return SdkHttpResponse(
        statusCode: 200,
        body: jsonEncode({
          'id': 'e2e-1',
          'title': 'End-to-End Video',
          'description': 'Full pipeline verified.',
          'thumbnail': 'https://cdn.example.org/thumbs/e2e-1.jpg',
          'duration_seconds': 600,
        }),
      );
    }
    return const SdkHttpResponse(statusCode: 404, body: 'Not Found');
  }
}

class _E2EResolver implements SourceResolver {
  @override
  String get resolverId => 'org.example.media.resolver';

  @override
  List<String> get supportedDomains => const ['example.org', 'cdn.example.org'];

  @override
  bool canResolve(String url) => url.startsWith('https://example.org/');

  @override
  Future<SdkResult<List<MediaSource>>> resolve({
    required MediaItem item,
    required ClientPlaybackCapabilities clientCapabilities,
    Map<String, String> authorizedHeaders = const {},
  }) async =>
      SdkSuccess([
        MediaSource(
          id: 'expired-src',
          url: 'https://cdn.example.org/expired.m3u8',
          type: 'hls',
          mimeType: 'application/vnd.apple.mpegurl',
          expiresAt:
              DateTime.now().toUtc().subtract(const Duration(minutes: 10)),
        ),
        const MediaSource(
          id: 'valid-src',
          url: 'https://cdn.example.org/master.m3u8',
          type: 'hls',
          mimeType: 'application/vnd.apple.mpegurl',
          quality: '1080p',
        ),
      ]);
}

void main() {
  test(
      'Full DeclarativeMediaProvider -> Search -> Details -> SourceResolver -> PlaybackNegotiator pipeline',
      () async {
    final client = UniversalMediaClient(
      retryPolicy: RetryPolicy(
        maxAttempts: 2,
        initialDelay: const Duration(milliseconds: 1),
      ),
    );
    final bundle = (client.pluginLoader
                .loadFromDirectory('../../plugins/providers/example-provider')
            as SdkSuccess<LoadedPluginBundle>)
        .value;

    final http = _PipelineMockHttpClient();
    final provider = DeclarativeMediaProvider(
      providerId: bundle.manifest.id,
      providerConfig: bundle.configs['provider']!,
      categoriesConfig: bundle.configs['categories']!,
      searchConfig: bundle.configs['search']!,
      detailsConfig: bundle.configs['details']!,
      httpClient: http,
      retryPolicy: RetryPolicy(
        maxAttempts: 2,
        initialDelay: const Duration(milliseconds: 1),
      ),
    );

    await client.registerProvider(provider);
    client.registerSourceResolver(_E2EResolver());

    // 1. Home feed (first attempt 503 -> fallback to approved mirror domain succeeds)
    final homeRes = await provider.getHomeFeed(page: 1);
    expect(homeRes, isA<SdkSuccess<CatalogPage>>());
    expect((homeRes as SdkSuccess<CatalogPage>).value.items.first.id,
        equals('e2e-1'));

    // 2. Search via SearchOrchestrator
    final searchEvents =
        await client.search(const SearchRequest(query: 'end')).toList();
    expect(searchEvents.expand((e) => e.items).length, equals(1));

    // 3. Details
    final detailsRes =
        await provider.getDetails('e2e-1', 'https://example.org/watch/e2e-1');
    expect(detailsRes, isA<SdkSuccess<MediaItem>>());
    final item = (detailsRes as SdkSuccess<MediaItem>).value;

    // 4. SourceResolver filters expired sources and keeps valid HLS
    final resolved = await client.sourceResolverEngine.resolve(
      item: item,
      capabilities: const ClientPlaybackCapabilities(supportedTypes: ['hls']),
    );
    expect(resolved, isA<SdkSuccess<List<MediaSource>>>());
    final sources = (resolved as SdkSuccess<List<MediaSource>>).value;
    expect(sources.length, equals(1));
    expect(sources.first.id, equals('valid-src'));

    // 5. PlaybackNegotiator produces PlaybackRequest
    final playback = client.negotiatePlayback(
      item: item,
      sources: sources,
      capabilities: const ClientPlaybackCapabilities(supportedTypes: ['hls']),
    );
    expect(playback, isA<SdkSuccess<PlaybackRequest>>());
    await client.dispose();
  });
}
