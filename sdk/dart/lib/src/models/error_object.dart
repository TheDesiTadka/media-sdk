enum SdkErrorCode {
  networkError('NETWORK_ERROR'),
  configurationError('CONFIGURATION_ERROR'),
  providerUnavailable('PROVIDER_UNAVAILABLE'),
  parsingError('PARSING_ERROR'),
  playbackError('PLAYBACK_ERROR'),
  downloadError('DOWNLOAD_ERROR'),
  securityError('SECURITY_ERROR'),
  rateLimited('RATE_LIMITED'),
  authRequired('AUTH_REQUIRED'),
  notFound('NOT_FOUND'),
  unsupportedCapability('UNSUPPORTED_CAPABILITY'),
  validationError('VALIDATION_ERROR');

  final String wireValue;
  const SdkErrorCode(this.wireValue);

  static SdkErrorCode fromWire(String wire) => SdkErrorCode.values.firstWhere(
        (e) => e.wireValue == wire,
        orElse: () => SdkErrorCode.validationError,
      );
}

class SdkError {
  final SdkErrorCode code;
  final String message;
  final int? httpStatus;
  final String? providerId;
  final bool retryable;
  final int? retryAfterSeconds;
  final DateTime? timestamp;
  final Map<String, dynamic>? details;

  const SdkError({
    required this.code,
    required this.message,
    this.httpStatus,
    this.providerId,
    this.retryable = false,
    this.retryAfterSeconds,
    this.timestamp,
    this.details,
  });

  factory SdkError.fromJson(Map<String, dynamic> json) => SdkError(
        code: SdkErrorCode.fromWire(json['code'] as String),
        message: json['message'] as String,
        httpStatus: json['http_status'] as int?,
        providerId: json['provider_id'] as String?,
        retryable: (json['retryable'] as bool?) ?? false,
        retryAfterSeconds: json['retry_after_seconds'] as int?,
        timestamp: json['timestamp'] != null
            ? DateTime.parse(json['timestamp'] as String)
            : null,
        details: json['details'] as Map<String, dynamic>?,
      );

  Map<String, dynamic> toJson() => {
        'code': code.wireValue,
        'message': message,
        if (providerId != null) 'provider_id': providerId,
        'retryable': retryable,
        if (retryAfterSeconds != null) 'retry_after_seconds': retryAfterSeconds,
        if (timestamp != null)
          'timestamp': timestamp!.toUtc().toIso8601String(),
        if (details != null) 'details': details,
      };
}

sealed class SdkResult<T> {
  const SdkResult();
}

final class SdkSuccess<T> extends SdkResult<T> {
  final T value;
  const SdkSuccess(this.value);
}

final class SdkFailure<T> extends SdkResult<T> {
  final SdkError error;
  const SdkFailure(this.error);
}
