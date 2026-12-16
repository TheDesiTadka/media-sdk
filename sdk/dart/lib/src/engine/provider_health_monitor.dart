import '../models/error_object.dart';

enum ProviderHealthStatus {
  enabled('enabled'),
  disabled('disabled'),
  degraded('degraded'),
  unavailable('unavailable'),
  configError('config_error'),
  networkError('network_error'),
  parserError('parser_error');

  final String wireValue;
  const ProviderHealthStatus(this.wireValue);
}

class ProviderHealth {
  final String providerId;
  final ProviderHealthStatus status;
  final int errorCount;
  final int? latencyMs;
  final DateTime? lastCheckedAt;
  final SdkError? lastError;

  const ProviderHealth({
    required this.providerId,
    required this.status,
    this.errorCount = 0,
    this.latencyMs,
    this.lastCheckedAt,
    this.lastError,
  });
}

class ProviderHealthMonitor {
  final Map<String, int> _errorCounts = {};
  final Map<String, ProviderHealth> _healthMap = {};

  void recordSuccess(String providerId, {int? latencyMs}) {
    _errorCounts[providerId] = 0;
    _healthMap[providerId] = ProviderHealth(
      providerId: providerId,
      status: ProviderHealthStatus.enabled,
      errorCount: 0,
      latencyMs: latencyMs,
      lastCheckedAt: DateTime.now().toUtc(),
    );
  }

  void recordError(String providerId, SdkError error,
      {bool isParserError = false}) {
    final count = (_errorCounts[providerId] ?? 0) + 1;
    _errorCounts[providerId] = count;
    final status = isParserError
        ? ProviderHealthStatus.parserError
        : (count >= 5
            ? ProviderHealthStatus.unavailable
            : (count >= 2
                ? ProviderHealthStatus.degraded
                : ProviderHealthStatus.enabled));

    _healthMap[providerId] = ProviderHealth(
      providerId: providerId,
      status: status,
      errorCount: count,
      lastCheckedAt: DateTime.now().toUtc(),
      lastError: error,
    );
  }

  ProviderHealthStatus statusOf(String providerId) =>
      _healthMap[providerId]?.status ?? ProviderHealthStatus.enabled;

  ProviderHealth healthOf(String providerId) =>
      _healthMap[providerId] ??
      ProviderHealth(
          providerId: providerId, status: ProviderHealthStatus.enabled);
}
