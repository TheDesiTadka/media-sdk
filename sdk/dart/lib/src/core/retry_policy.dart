import 'dart:math';

import 'cancellation_token.dart';

class RetryPolicy {
  final int maxAttempts;
  final Duration initialDelay;
  final double backoffFactor;
  final double jitterRatio;
  final Random _random;

  RetryPolicy({
    this.maxAttempts = 3,
    this.initialDelay = const Duration(milliseconds: 50),
    this.backoffFactor = 2.0,
    this.jitterRatio = 0.25,
    Random? random,
  }) : _random = random ?? Random();

  Future<T> execute<T>(
    Future<T> Function(int attempt) action, {
    bool Function(Object error)? shouldRetry,
    CancellationToken? cancelToken,
  }) async {
    var delay = initialDelay;
    Object? lastError;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      cancelToken?.throwIfCancelled();
      try {
        return await action(attempt);
      } catch (e) {
        lastError = e;
        if (attempt >= maxAttempts ||
            e is OperationCancelledException ||
            (shouldRetry != null && !shouldRetry(e))) {
          rethrow;
        }
        final baseMs = delay.inMilliseconds;
        final jitterMs = jitterRatio > 0
            ? (_random.nextDouble() * jitterRatio * baseMs).round()
            : 0;
        await Future<void>.delayed(Duration(milliseconds: baseMs + jitterMs));
        delay = Duration(
          milliseconds: (baseMs * backoffFactor).round(),
        );
      }
    }
    throw lastError ?? StateError('RetryPolicy exhausted without result');
  }
}
