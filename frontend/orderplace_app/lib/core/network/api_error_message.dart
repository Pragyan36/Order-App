import 'package:dio/dio.dart';

/// Extracts a user-facing message from API errors (`{ message: "..." }`)
/// or [DioException], with an optional fallback when none is available.
String apiErrorMessage(Object error, {String? fallback}) {
  if (error is DioException) {
    if (_isConnectionError(error)) {
      return 'Cannot reach the server. Start the backend and try again.';
    }

    final data = error.response?.data;
    if (data is Map) {
      final message = data['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
      if (message is List) {
        final lines = message
            .map((item) => item.toString().trim())
            .where((line) => line.isNotEmpty);
        if (lines.isNotEmpty) {
          return lines.join('\n');
        }
      }
    }

    final dioMessage = error.message?.trim();
    if (dioMessage != null &&
        dioMessage.isNotEmpty &&
        !_isLowLevelNetworkMessage(dioMessage)) {
      return dioMessage;
    }
  }

  if (fallback != null && fallback.isNotEmpty) {
    return fallback;
  }

  final text = error.toString();
  if (_isLowLevelNetworkMessage(text)) {
    return 'Cannot reach the server. Start the backend and try again.';
  }

  const prefix = 'Exception: ';
  if (text.startsWith(prefix)) {
    return text.substring(prefix.length);
  }
  return text;
}

bool _isConnectionError(DioException error) {
  return error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.sendTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      (error.message != null && _isLowLevelNetworkMessage(error.message!));
}

bool _isLowLevelNetworkMessage(String message) {
  final lower = message.toLowerCase();
  return lower.contains('xmlhttprequest') ||
      lower.contains('connection errored') ||
      lower.contains('network layer') ||
      lower.contains('failed host lookup') ||
      lower.contains('connection refused') ||
      lower.contains('socketexception');
}
