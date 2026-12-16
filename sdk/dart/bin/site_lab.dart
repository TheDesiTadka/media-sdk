import 'dart:convert';
import 'dart:io';

import 'package:universal_media_sdk/universal_media_sdk.dart';

class _LabDirectProvider implements MediaProvider {
  @override
  final String providerId;

  @override
  List<String> get capabilities =>
      const ['catalog', 'categories', 'search', 'metadata'];

  _LabDirectProvider(this.providerId);

  @override
  Future<SdkResult<void>> initialize() async => const SdkSuccess(null);

  @override
  Future<SdkResult<String>> checkHealth() async => const SdkSuccess('healthy');

  @override
  Future<SdkResult<List<Category>>> getCategories() async => const SdkSuccess([
        Category(
            id: 'featured',
            name: 'Featured',
            url: 'https://example.org/category/featured'),
        Category(
            id: 'documentary',
            name: 'Documentary',
            url: 'https://example.org/category/documentary'),
      ]);

  @override
  Future<SdkResult<CatalogPage>> getHomeFeed({int page = 1}) async =>
      SdkSuccess(CatalogPage(
        providerId: providerId,
        items: [
          MediaItem(
            id: 'vid-001',
            providerId: providerId,
            contentType: 'video',
            title: 'Sample Open Documentary',
            detailUrl: 'https://example.org/watch/vid-001',
            thumbnailUrl: 'https://cdn.example.org/thumbs/vid-001.jpg',
            durationSeconds: 1200,
            playbackAvailability: 'authorized',
          ),
        ],
        pagination: PaginationInfo(page: page, pageSize: 20, hasNextPage: true),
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
      SdkSuccess(MediaItem(
        id: itemId,
        providerId: providerId,
        contentType: 'video',
        title: 'Sample Open Documentary',
        description: 'Synthetic open-license test fixture.',
        detailUrl: detailUrl,
        thumbnailUrl: 'https://cdn.example.org/thumbs/vid-001.jpg',
        durationSeconds: 1200,
        playbackAvailability: 'authorized',
      ));

  @override
  Future<void> dispose() async {}
}

class _LabSourceResolver implements SourceResolver {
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
  }) async =>
      const SdkSuccess([
        MediaSource(
          id: 'src-hls-auto',
          url: 'https://cdn.example.org/streams/sample/master.m3u8',
          type: 'hls',
          mimeType: 'application/x-mpegURL',
          quality: 'auto',
          canPlay: true,
          canDownload: true,
          downloadType: 'hls_offline',
        ),
      ]);
}

Future<void> main(List<String> args) async {
  var providerId = 'org.example.media.provider';
  var mode = 'both';
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--provider' && i + 1 < args.length) {
      providerId = args[i + 1];
    }
    if (args[i] == '--mode' && i + 1 < args.length) mode = args[i + 1];
  }

  final out = <String, dynamic>{'provider_id': providerId, 'mode': mode};

  if (mode == 'both' || mode == 'plugin') {
    final client = UniversalMediaClient();
    final manifestFile =
        File('../../plugins/providers/example-provider/plugin.json');
    if (manifestFile.existsSync()) {
      final manifest = PluginManifest.fromJson(
          jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>);
      final reg = client.pluginManager.registerPlugin(manifest);
      out['plugin_register_ok'] = reg is SdkSuccess<void>;
    }
    final provider = _LabDirectProvider(providerId);
    await client.registerProvider(provider);
    client.registerSourceResolver(_LabSourceResolver());
    final cats = await provider.getCategories();
    final searchRes =
        await client.search(const SearchRequest(query: 'sample')).toList();
    final details = await provider.getDetails(
        'vid-001', 'https://example.org/watch/vid-001');
    final item = (details as SdkSuccess<MediaItem>).value;
    final sources = await client.sourceResolverEngine.resolve(
      item: item,
      capabilities:
          const ClientPlaybackCapabilities(supportedTypes: ['hls', 'mp4']),
    );
    final playback = client.negotiatePlayback(
      item: item,
      sources: (sources as SdkSuccess<List<MediaSource>>).value,
      capabilities:
          const ClientPlaybackCapabilities(supportedTypes: ['hls', 'mp4']),
    );
    out['plugin_mode'] = {
      'categories_count': (cats as SdkSuccess<List<Category>>).value.length,
      'search_events': searchRes.length,
      'playback_negotiated': playback is SdkSuccess<PlaybackRequest>,
    };
    await client.dispose();
  }

  if (mode == 'both' || mode == 'no-plugin') {
    final direct = _LabDirectProvider(providerId);
    await direct.initialize();
    final home = await direct.getHomeFeed();
    await direct.dispose();
    out['no_plugin_mode'] = {
      'direct_home_items': (home as SdkSuccess<CatalogPage>).value.items.length,
    };
  }

  stdout.writeln(jsonEncode(out));
}
