import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/api_request.dart';
import '../models/api_response.dart';

/// Executes API requests using Dio.
class ApiService {
  ApiService() : _dio = Dio();

  final Dio _dio;

  /// Sends an API request and returns the response.
  Future<ApiResponse> send(ApiRequest request) async {
    final stopwatch = Stopwatch()..start();

    try {
      final options = Options(
        method: request.method.name.toUpperCase(),
        headers: _buildHeaders(request),
      );

      final uri = _buildUri(request);
      final data = _buildBody(request);

      final response = await _dio.request<Object?>(
        uri.toString(),
        data: data,
        options: options,
      );

      stopwatch.stop();

      final body = response.data == null
          ? ''
          : response.data is String
              ? response.data! as String
              : jsonEncode(response.data);

      return ApiResponse(
        statusCode: response.statusCode ?? 0,
        body: body,
        headers: response.headers.map,
        duration: stopwatch.elapsed,
      );
    } on DioException catch (e) {
      stopwatch.stop();
      return ApiResponse(
        statusCode: e.response?.statusCode ?? 0,
        body: e.response?.data?.toString() ?? '',
        headers: e.response?.headers.map ?? const {},
        duration: stopwatch.elapsed,
        error: e.message,
      );
    }
  }

  Map<String, String> _buildHeaders(ApiRequest request) {
    final headers = Map<String, String>.from(request.headers);

    switch (request.auth?.type) {
      case ApiAuthType.bearer:
        final token = request.auth!.token;
        if (token != null && token.isNotEmpty) {
          headers['Authorization'] = 'Bearer $token';
        }
      case ApiAuthType.basic:
        final username = request.auth!.username ?? '';
        final password = request.auth!.password ?? '';
        final credentials = base64Encode(utf8.encode('$username:$password'));
        headers['Authorization'] = 'Basic $credentials';
      case ApiAuthType.apiKey:
        final keyName = request.auth!.apiKeyName;
        final keyValue = request.auth!.apiKeyValue;
        if (keyName != null && keyValue != null) {
          if (request.auth!.apiKeyInHeader) {
            headers[keyName] = keyValue;
          }
        }
      case ApiAuthType.none:
      case null:
        break;
    }

    if (request.bodyType == ApiBodyType.json) {
      headers['Content-Type'] ??= 'application/json';
    } else if (request.bodyType == ApiBodyType.xml) {
      headers['Content-Type'] ??= 'application/xml';
    } else if (request.bodyType == ApiBodyType.form) {
      headers['Content-Type'] ??= 'application/x-www-form-urlencoded';
    }

    return headers;
  }

  Uri _buildUri(ApiRequest request) {
    final uri = Uri.parse(request.url);
    if (request.queryParams.isEmpty) return uri;
    return uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        ...request.queryParams,
      },
    );
  }

  Object? _buildBody(ApiRequest request) {
    if (request.body == null || request.body!.isEmpty) return null;
    if (request.bodyType == ApiBodyType.json) {
      try {
        return jsonDecode(request.body!);
      } on FormatException {
        return request.body;
      }
    }
    return request.body;
  }
}
