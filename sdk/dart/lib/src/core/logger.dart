enum LogLevel { debug, info, warn, error }

abstract interface class SdkLogger {
  void log(LogLevel level, String tag, String message,
      [Map<String, Object?> fields = const {}]);
}

class RedactingSdkLogger implements SdkLogger {
  static const _sensitiveKeys = {
    'authorization',
    'cookie',
    'set-cookie',
    'x-api-key',
    'token',
    'password',
    'secret',
  };

  final void Function(String line) _sink;

  RedactingSdkLogger([void Function(String line)? sink])
      : _sink = sink ?? print;

  static Map<String, Object?> redactMap(Map<String, Object?> input) {
    return input.map((k, v) {
      if (_sensitiveKeys.contains(k.toLowerCase())) {
        return MapEntry(k, '[REDACTED]');
      }
      if (v is String &&
          RegExp(r'(bearer\s+\S+|token=\S+|ghp_\S+|gho_\S+)',
                  caseSensitive: false)
              .hasMatch(v)) {
        return MapEntry(k, '[REDACTED]');
      }
      return MapEntry(k, v);
    });
  }

  @override
  void log(LogLevel level, String tag, String message,
      [Map<String, Object?> fields = const {}]) {
    final safeFields = redactMap(fields);
    _sink(
        '[${level.name.toUpperCase()}][$tag] $message ${safeFields.isEmpty ? '' : safeFields}');
  }
}
