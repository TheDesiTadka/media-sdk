import '../contracts/provider.dart';
import '../core/cancellation_token.dart';
import '../models/error_object.dart';
import '../models/media_item.dart';
import 'provider_health_monitor.dart';

class ProviderEngine {
  final ProviderHealthMonitor healthMonitor;
  final Map<String, MediaProvider> _providers = {};

  ProviderEngine({ProviderHealthMonitor? healthMonitor})
      : healthMonitor = healthMonitor ?? ProviderHealthMonitor();

  Future<SdkResult<void>> registerProvider(MediaProvider provider) async {
    final initRes = await provider.initialize();
    if (initRes is SdkFailure<void>) {
      healthMonitor.recordError(provider.providerId, initRes.error);
      return initRes;
    }
    _providers[provider.providerId] = provider;
    healthMonitor.recordSuccess(provider.providerId);
    return const SdkSuccess(null);
  }

  List<MediaProvider> get providers => List.unmodifiable(_providers.values);
  MediaProvider? getProvider(String id) => _providers[id];

  Future<SdkResult<CatalogPage>> getHomeFeed(
    String providerId, {
    int page = 1,
    CancellationToken? cancelToken,
  }) async {
    cancelToken?.throwIfCancelled();
    final provider = _providers[providerId];
    if (provider == null) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.providerUnavailable,
        providerId: providerId,
        message: 'Provider "$providerId" is not registered.',
      ));
    }
    final sw = Stopwatch()..start();
    final res = await provider.getHomeFeed(page: page);
    sw.stop();
    if (res is SdkSuccess<CatalogPage>) {
      healthMonitor.recordSuccess(providerId,
          latencyMs: sw.elapsedMilliseconds);
    } else if (res is SdkFailure<CatalogPage>) {
      healthMonitor.recordError(providerId, res.error,
          isParserError: res.error.code == SdkErrorCode.parsingError);
    }
    return res;
  }

  Future<void> disposeAll() async {
    for (final p in _providers.values) {
      await p.dispose();
    }
    _providers.clear();
  }
}
