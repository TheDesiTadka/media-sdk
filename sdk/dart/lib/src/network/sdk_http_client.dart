import '../models/error_object.dart';
import '../security/url_security_validator.dart';

class SdkHttpResponse {
  final int statusCode;
  final Map<String, String> headers;
  final String body;
  const SdkHttpResponse(
      {required this.statusCode, this.headers = const {}, required this.body});
}

abstract interface class SdkHttpClient {
  Future<SdkHttpResponse> get(String url,
      {Map<String, String> headers = const {}, int timeoutMs = 15000});
}

class RedirectValidatingHttpClient {
  final SdkHttpClient _inner;
  final int maxRedirects;
  final int maxResponseBytes;

  RedirectValidatingHttpClient(
    this._inner, {
    this.maxRedirects = 5,
    this.maxResponseBytes = 5242880,
  });

  Future<SdkResult<SdkHttpResponse>> safeGet(
    String initialUrl, {
    Map<String, String> headers = const {},
    int timeoutMs = 15000,
  }) async {
    var currentUrl = initialUrl;
    for (var hop = 0; hop <= maxRedirects; hop++) {
      if (!UrlSecurityValidator.isUrlSafe(currentUrl)) {
        return SdkFailure(SdkError(
          code: SdkErrorCode.securityError,
          message: 'Blocked unsafe URL or redirect target: $currentUrl',
        ));
      }
      final resp =
          await _inner.get(currentUrl, headers: headers, timeoutMs: timeoutMs);
      if (resp.body.length > maxResponseBytes) {
        return const SdkFailure(SdkError(
          code: SdkErrorCode.securityError,
          message: 'Response exceeded maxResponseBytes ceiling.',
        ));
      }
      if (resp.statusCode >= 300 && resp.statusCode < 400) {
        final loc = resp.headers['location'] ?? resp.headers['Location'];
        if (loc == null || loc.isEmpty) {
          return const SdkFailure(SdkError(
            code: SdkErrorCode.networkError,
            message: 'Redirect missing Location header.',
          ));
        }
        currentUrl = Uri.parse(currentUrl).resolve(loc).toString();
        continue;
      }
      return SdkSuccess(resp);
    }
    return const SdkFailure(SdkError(
      code: SdkErrorCode.networkError,
      message: 'Exceeded maximum redirect limit.',
    ));
  }
}
