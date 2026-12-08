import 'dart:async';
import 'dart:io';

/// A user-presentable failure from the Lemmy API or the network layer.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.isUnauthorized = false,
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;

  /// The stored session is no longer accepted by the instance.
  final bool isUnauthorized;

  /// No HTTP response was received (connection, TLS or timeout failure).
  final bool isNetworkError;

  @override
  String toString() => message;

  static ApiException network(Object error) {
    if (error is TimeoutException) {
      return const ApiException(
        'The instance took too long to respond. Check your connection and try again.',
        isNetworkError: true,
      );
    }
    if (error is SocketException) {
      return const ApiException(
        'Could not reach the instance. Check your connection and the instance URL.',
        isNetworkError: true,
      );
    }
    if (error is HttpException) {
      return const ApiException(
        'The connection to the instance failed. Try again.',
        isNetworkError: true,
      );
    }
    return const ApiException(
      'A network error occurred. Check your connection and try again.',
      isNetworkError: true,
    );
  }

  static String friendly(Object error) {
    if (error is ApiException) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
