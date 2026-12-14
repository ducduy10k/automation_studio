import 'package:equatable/equatable.dart';

/// Result of executing an API request.
class ApiResponse extends Equatable {
  const ApiResponse({
    required this.statusCode,
    required this.body,
    this.headers = const {},
    this.duration,
    this.error,
  });

  final int statusCode;
  final String body;
  final Map<String, List<String>> headers;
  final Duration? duration;
  final String? error;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;

  @override
  List<Object?> get props => [statusCode, body, headers, duration, error];
}
