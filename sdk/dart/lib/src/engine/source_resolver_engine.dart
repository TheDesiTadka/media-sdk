import '../contracts/source_resolver.dart';
import '../core/cancellation_token.dart';
import '../models/error_object.dart';
import '../models/media_item.dart';
import '../models/media_source.dart';
import '../models/playback_request.dart';
import '../security/permission_guard.dart';
import '../security/url_security_validator.dart';

class SourceResolverEngine {
  final List<SourceResolver> _resolvers = [];

  void register(SourceResolver resolver) {
    _resolvers.add(resolver);
  }

  Future<SdkResult<List<MediaSource>>> resolve({
    required MediaItem item,
    required ClientPlaybackCapabilities capabilities,
    Map<String, String> authorizedHeaders = const {},
    CancellationToken? cancelToken,
  }) async {
    cancelToken?.throwIfCancelled();
    if (!UrlSecurityValidator.isUrlSafe(item.detailUrl)) {
      return const SdkFailure(SdkError(
        code: SdkErrorCode.securityError,
        message: 'Rejected unsafe item detailUrl.',
      ));
    }

    for (final resolver in _resolvers) {
      if (!resolver.canResolve(item.detailUrl)) continue;
      if (!PluginPermissionGuard.isDomainAllowed(
          item.detailUrl, resolver.supportedDomains)) {
        return SdkFailure(SdkError(
          code: SdkErrorCode.securityError,
          message:
              'Resolver "${resolver.resolverId}" is not authorized for domain of ${item.detailUrl}',
        ));
      }
      final res = await resolver.resolve(
        item: item,
        clientCapabilities: capabilities,
        authorizedHeaders: authorizedHeaders,
      );
      if (res is SdkSuccess<List<MediaSource>>) {
        final safeSources = res.value
            .where(
                (s) => UrlSecurityValidator.isUrlSafe(s.url) && !s.isExpired())
            .toList();
        return SdkSuccess(safeSources);
      }
      return res;
    }

    return SdkFailure(SdkError(
      code: SdkErrorCode.notFound,
      providerId: item.providerId,
      message: 'No registered SourceResolver matched ${item.detailUrl}',
    ));
  }
}
