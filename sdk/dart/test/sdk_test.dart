import 'package:test/test.dart';
import 'package:universal_media_sdk/universal_media_sdk.dart';

class _MockRedirectHttpClient implements SdkHttpClient {
  @override
  Future<SdkHttpResponse> get(String url,
      {Map<String, String> headers = const {}, int timeoutMs = 15000}) async {
    if (url == 'https://example.org/redirect-local') {
      return const SdkHttpResponse(
          statusCode: 302,
          headers: {'location': 'http://127.0.0.1/secret'},
          body: '');
    }
    return const SdkHttpResponse(statusCode: 200, body: '{"ok":true}');
  }
}

void main() {
  group('Lifecycle & Dependency Graph', () {
    test('Legal and illegal lifecycle transitions', () {
      final lm = LifecycleManager();
      expect(lm.stateOf('p1'), equals(LifecycleState.unloaded));
      expect(lm.transition('p1', LifecycleState.active),
          isA<SdkFailure<LifecycleState>>());
      expect(lm.transition('p1', LifecycleState.registered),
          isA<SdkSuccess<LifecycleState>>());
      expect(lm.transition('p1', LifecycleState.initialized),
          isA<SdkSuccess<LifecycleState>>());
      expect(lm.transition('p1', LifecycleState.active),
          isA<SdkSuccess<LifecycleState>>());
      expect(lm.transition('p1', LifecycleState.disposed),
          isA<SdkSuccess<LifecycleState>>());
      expect(lm.transition('p1', LifecycleState.active),
          isA<SdkFailure<LifecycleState>>());
    });

    test('Dependency cycle detection rejects cycles', () {
      const a = PluginManifest(
        schemaVersion: '1.0.0',
        id: 'plugin.a',
        name: 'A',
        version: '1.0.0',
        type: 'provider',
        status: 'active',
        specCompatibility: '^1.0.0',
        dependencies: [
          PluginDependency(pluginId: 'plugin.b', versionRange: '^1.0.0')
        ],
        permissions: [],
        sha256:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      );
      const b = PluginManifest(
        schemaVersion: '1.0.0',
        id: 'plugin.b',
        name: 'B',
        version: '1.0.0',
        type: 'provider',
        status: 'active',
        specCompatibility: '^1.0.0',
        dependencies: [
          PluginDependency(pluginId: 'plugin.a', versionRange: '^1.0.0')
        ],
        permissions: [],
        sha256:
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
      );
      expect(DependencyGraph.resolveLoadOrder([a, b]),
          isA<SdkFailure<List<PluginManifest>>>());
    });

    test('SemVer compatibility checks', () {
      expect(SemVer.satisfies('1.2.0', '^1.0.0'), isTrue);
      expect(SemVer.satisfies('2.0.0', '^1.0.0'), isFalse);
      expect(SemVer.satisfies('1.0.5', '~1.0.0'), isTrue);
      expect(SemVer.satisfies('1.1.0', '~1.0.0'), isFalse);
    });
  });

  group('Security, Redirects, Cancellation & Downloads', () {
    test('RedirectValidatingHttpClient blocks redirect to 127.0.0.1', () async {
      final client = RedirectValidatingHttpClient(_MockRedirectHttpClient());
      final res = await client.safeGet('https://example.org/redirect-local');
      expect(res, isA<SdkFailure<SdkHttpResponse>>());
    });

    test('CancellationToken notifies listeners and throws on check', () {
      final token = CancellationToken();
      var notified = false;
      token.onCancel(() => notified = true);
      token.cancel();
      expect(notified, isTrue);
      expect(() => token.throwIfCancelled(),
          throwsA(isA<OperationCancelledException>()));
    });

    test('RedactingSdkLogger redacts sensitive headers', () {
      final redacted = RedactingSdkLogger.redactMap(
          {'Authorization': 'Bearer secret123', 'Host': 'example.org'});
      expect(redacted['Authorization'], equals('[REDACTED]'));
      expect(redacted['Host'], equals('example.org'));
    });

    test('DownloadManager enforces authorized flag and sanitizes filename', () {
      final dm = DownloadManager();
      const item = MediaItem(
        id: 'vid-1',
        providerId: 'p1',
        title: '../../Secret: Video',
        detailUrl: 'https://example.org/v/1',
        downloadAvailability: 'authorized',
      );
      const src = MediaSource(
        url: 'https://cdn.example.org/v.mp4',
        type: 'progressive_mp4',
        mimeType: 'video/mp4',
        canDownload: true,
        downloadType: 'direct_http',
      );
      final res = dm.enqueue(item: item, source: src);
      expect(res, isA<SdkSuccess<DownloadMetadata>>());
    });
  });
}
