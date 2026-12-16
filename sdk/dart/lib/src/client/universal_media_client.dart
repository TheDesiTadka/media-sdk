import 'dart:convert';

import '../contracts/cache_store.dart';
import '../contracts/provider.dart';
import '../contracts/source_resolver.dart';
import '../core/cancellation_token.dart';
import '../core/logger.dart';
import '../core/retry_policy.dart';
import '../engine/domain_fallback_manager.dart';
import '../engine/download_manager.dart';
import '../engine/metadata_enricher.dart';
import '../engine/playback_negotiator.dart';
import '../engine/plugin_loader.dart';
import '../engine/plugin_manager.dart';
import '../engine/provider_engine.dart';
import '../engine/provider_health_monitor.dart';
import '../engine/search_orchestrator.dart';
import '../engine/source_resolver_engine.dart';
import '../engine/subtitle_manager.dart';
import '../models/error_object.dart';
import '../models/media_item.dart';
import '../models/media_source.dart';
import '../models/playback_request.dart';
import '../models/provider_manifest.dart';
import '../models/search_models.dart';
import '../security/signature_verifier.dart';
import '../security/url_security_validator.dart';

class UniversalMediaClient {
  final PluginManager pluginManager;
  final PluginLoader pluginLoader;
  final ProviderEngine providerEngine;
  late final SearchOrchestrator searchOrchestrator =
      SearchOrchestrator(providerEngine);
  final SourceResolverEngine sourceResolverEngine;
  final PlaybackNegotiator playbackNegotiator;
  final SubtitleManager subtitleManager;
  final DownloadManager downloadManager;
  final MetadataEnricher metadataEnricher;
  final ProviderHealthMonitor healthMonitor;
  final DomainFallbackManager domainFallbackManager;
  final RetryPolicy retryPolicy;
  final CacheStore cacheStore;
  final SignatureVerifier? signatureVerifier;
  final ConfigurationMigrator configurationMigrator;
  final SdkLogger logger;

  ConfigurationManifest? _activeManifest;

  UniversalMediaClient({
    PluginManager? pluginManager,
    PluginLoader? pluginLoader,
    ProviderEngine? providerEngine,
    SourceResolverEngine? sourceResolverEngine,
    PlaybackNegotiator? playbackNegotiator,
    SubtitleManager? subtitleManager,
    DownloadManager? downloadManager,
    MetadataEnricher? metadataEnricher,
    ProviderHealthMonitor? healthMonitor,
    DomainFallbackManager? domainFallbackManager,
    RetryPolicy? retryPolicy,
    CacheStore? cacheStore,
    this.signatureVerifier,
    ConfigurationMigrator? configurationMigrator,
    SdkLogger? logger,
  })  : pluginManager = pluginManager ?? PluginManager(),
        pluginLoader = pluginLoader ?? PluginLoader(),
        providerEngine = providerEngine ?? ProviderEngine(),
        sourceResolverEngine = sourceResolverEngine ?? SourceResolverEngine(),
        playbackNegotiator = playbackNegotiator ?? PlaybackNegotiator(),
        subtitleManager = subtitleManager ?? SubtitleManager(),
        downloadManager = downloadManager ?? DownloadManager(),
        metadataEnricher = metadataEnricher ?? MetadataEnricher(),
        healthMonitor = healthMonitor ?? ProviderHealthMonitor(),
        domainFallbackManager =
            domainFallbackManager ?? DomainFallbackManager(),
        retryPolicy = retryPolicy ?? RetryPolicy(),
        cacheStore = cacheStore ?? InMemoryCacheStore(),
        configurationMigrator =
            configurationMigrator ?? NoOpConfigurationMigrator(),
        logger = logger ?? RedactingSdkLogger();

  ConfigurationManifest? get activeManifest => _activeManifest;

  SdkResult<ConfigurationManifest> loadConfigurationJson(String rawJson,
      {int currentConfigVersion = 0}) {
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final manifest = ConfigurationManifest.fromJson(decoded);
      if (manifest.configVersion < currentConfigVersion) {
        return const SdkFailure(SdkError(
          code: SdkErrorCode.securityError,
          message:
              'Anti-rollback check failed: incoming config_version is older than current.',
        ));
      }
      if (manifest.isExpired()) {
        return const SdkFailure(SdkError(
          code: SdkErrorCode.configurationError,
          message: 'Configuration manifest is expired.',
        ));
      }
      for (final p in manifest.providers) {
        if (!UrlSecurityValidator.isUrlSafe(p.baseUrl)) {
          return SdkFailure(SdkError(
            code: SdkErrorCode.securityError,
            providerId: p.id,
            message: 'Rejected unsafe provider baseUrl: ${p.baseUrl}',
          ));
        }
      }
      _activeManifest = manifest;
      return SdkSuccess(manifest);
    } catch (e) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.configurationError,
        message: 'Failed to parse configuration manifest: $e',
      ));
    }
  }

  Future<SdkResult<void>> registerProvider(MediaProvider provider) =>
      providerEngine.registerProvider(provider);

  void registerSourceResolver(SourceResolver resolver) =>
      sourceResolverEngine.register(resolver);

  Stream<SearchResponse> search(SearchRequest request,
          {CancellationToken? cancelToken}) =>
      searchOrchestrator.search(request, cancelToken: cancelToken);

  SdkResult<PlaybackRequest> negotiatePlayback({
    required MediaItem item,
    required List<MediaSource> sources,
    required ClientPlaybackCapabilities capabilities,
  }) =>
      playbackNegotiator.negotiate(
          item: item, sources: sources, capabilities: capabilities);

  Future<void> dispose() async {
    await providerEngine.disposeAll();
  }
}
