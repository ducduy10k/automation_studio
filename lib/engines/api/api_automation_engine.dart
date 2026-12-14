import 'dart:convert';

import '../../core/errors/failure.dart';
import '../../core/interfaces/automation_engine.dart';
import '../../core/interfaces/execution_context.dart';
import '../../features/api_client/models/api_request.dart';
import '../../features/api_client/services/api_request_repository.dart';
import '../../features/api_client/services/api_service.dart';

/// API automation engine for executing HTTP-based keywords.
class ApiAutomationEngine implements AutomationEngine {
  ApiAutomationEngine({this.projectPath});

  final ApiService _service = ApiService();
  final String? projectPath;
  ApiRequest? _lastRequest;
  int _lastStatusCode = 0;
  String _lastResponseBody = '';

  @override
  String get id => 'api';

  @override
  String get name => 'API Automation Engine';

  @override
  List<String> get supportedPlatforms => const [];

  @override
  Future<void> initialize(ExecutionContext context) async {}

  /// Returns the most recently sent request.
  ApiRequest? get lastRequest => _lastRequest;

  /// Sends a saved API request from the project's APIRequests folder.
  Future<String> _sendSavedRequest(String requestId) async {
    final path = projectPath;
    if (path == null || path.isEmpty) {
      throw const AutomationFailure(
        message: 'Project path is required to load a saved API request.',
        code: 'API_NO_PROJECT_PATH',
      );
    }
    final repository = ApiRequestRepository(projectPath: path);
    final request = await repository.findById(requestId);
    if (request == null) {
      throw AutomationFailure(
        message: 'Saved API request not found: $requestId',
        code: 'API_REQUEST_NOT_FOUND',
      );
    }
    return sendRequest(request);
  }

  /// Sends an API request and stores the response for subsequent verify keywords.
  Future<String> sendRequest(ApiRequest request) async {
    _lastRequest = request;
    final response = await _service.send(request);
    _lastStatusCode = response.statusCode;
    _lastResponseBody = response.body;
    if (response.error != null && response.error!.isNotEmpty) {
      throw AutomationFailure(
        message: 'API request failed: ${response.error}',
        code: 'API_REQUEST_FAILED',
        details: {
          'statusCode': response.statusCode,
          'body': response.body,
        },
      );
    }
    return response.body;
  }

  /// Verifies the status code of the last response.
  bool verifyStatusCode(int expected) {
    if (_lastStatusCode != expected) {
      throw AutomationFailure(
        message: 'Expected status code $expected but got $_lastStatusCode',
        code: 'API_STATUS_CODE_MISMATCH',
      );
    }
    return true;
  }

  /// Verifies the last response body contains [expectedText].
  bool verifyResponseContains(String expectedText) {
    if (!_lastResponseBody.contains(expectedText)) {
      throw AutomationFailure(
        message: 'Response does not contain "$expectedText"',
        code: 'API_RESPONSE_NOT_CONTAIN',
        details: {'body': _lastResponseBody},
      );
    }
    return true;
  }

  /// Verifies a JSON path value in the last response equals [expectedValue].
  bool verifyJsonPath(String jsonPath, String expectedValue) {
    final actual = _extractJsonPath(jsonPath);
    final actualString = actual?.toString() ?? '';
    if (actualString != expectedValue) {
      throw AutomationFailure(
        message: 'JSON path "$jsonPath" expected "$expectedValue" but got "$actualString"',
        code: 'API_JSON_PATH_MISMATCH',
      );
    }
    return true;
  }

  /// Extracts a value from the last response using a simple JSON path.
  Object? extractJsonPath(String jsonPath) => _extractJsonPath(jsonPath);

  /// Returns the body of the last response.
  String getLastResponse() => _lastResponseBody;

  @override
  Future<Object?> execute(String keywordId, Map<String, Object?> parameters) async {
    switch (keywordId) {
      case 'api.sendRequest':
        final request = _buildRequest(parameters);
        return sendRequest(request);
      case 'api.sendSavedRequest':
        final requestId = parameters['requestId'] as String? ?? '';
        return _sendSavedRequest(requestId);
      case 'api.verifyStatusCode':
        final expected = (parameters['expectedStatusCode'] as num?)?.toInt() ?? 200;
        return verifyStatusCode(expected);
      case 'api.verifyResponseContains':
        final expectedText = parameters['expectedText'] as String? ?? '';
        return verifyResponseContains(expectedText);
      case 'api.verifyJsonPath':
        final jsonPath = parameters['jsonPath'] as String? ?? '';
        final expectedValue = parameters['expectedValue'] as String? ?? '';
        return verifyJsonPath(jsonPath, expectedValue);
      case 'api.setVariableFromResponse':
        final jsonPath = parameters['jsonPath'] as String?;
        return jsonPath != null && jsonPath.isNotEmpty
            ? extractJsonPath(jsonPath)
            : getLastResponse();
    }
    return null;
  }

  @override
  Future<void> dispose() async {}

  @override
  Future<EngineCheckResult> checkEnvironment() async {
    return const EngineCheckResult(
      ready: true,
      items: [
        EngineCheckItem(
          name: 'HTTP client',
          ready: true,
          message: 'Dart HTTP client available',
        ),
      ],
    );
  }

  Object? _extractJsonPath(String jsonPath) {
    final json = _parseJson(_lastResponseBody);
    if (json == null) return null;
    final path = jsonPath.trim();
    if (path == '\$' || path.isEmpty) return json;
    final segments = _parseJsonPath(path);
    Object? current = json;
    for (final segment in segments) {
      if (current is Map) {
        current = current[segment];
      } else if (current is List && int.tryParse(segment) != null) {
        final index = int.parse(segment);
        current = index >= 0 && index < current.length ? current[index] : null;
      } else {
        return null;
      }
    }
    return current;
  }

  Object? _parseJson(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  List<String> _parseJsonPath(String path) {
    final trimmed = path.startsWith('\$') ? path.substring(1).trim() : path.trim();
    if (trimmed.isEmpty) return const [];
    final segments = <String>[];
    final buffer = StringBuffer();
    var inBracket = false;
    for (var i = 0; i < trimmed.length; i++) {
      final ch = trimmed[i];
      if (ch == '[') {
        if (buffer.isNotEmpty) {
          segments.add(buffer.toString());
          buffer.clear();
        }
        inBracket = true;
      } else if (ch == ']') {
        if (buffer.isNotEmpty) {
          segments.add(buffer.toString());
          buffer.clear();
        }
        inBracket = false;
      } else if (ch == '.' && !inBracket) {
        if (buffer.isNotEmpty) {
          segments.add(buffer.toString());
          buffer.clear();
        }
      } else {
        buffer.write(ch);
      }
    }
    if (buffer.isNotEmpty) {
      segments.add(buffer.toString());
    }
    return segments;
  }

  ApiRequest _buildRequest(Map<String, Object?> parameters) {
    final methodName = (parameters['method'] as String? ?? 'GET').toLowerCase();
    final method = ApiMethod.values.byName(methodName);
    final url = parameters['url'] as String? ?? '';
    final headers = _mapString(parameters['headers']);
    final queryParams = _mapString(parameters['queryParams']);
    final body = parameters['body'] as String?;
    final bodyTypeName = (parameters['bodyType'] as String? ?? 'json').toLowerCase();
    final bodyType = ApiBodyType.values.byName(bodyTypeName);

    final authTypeName = (parameters['authType'] as String? ?? 'none').toLowerCase();
    final authType = ApiAuthType.values.byName(authTypeName);
    final auth = ApiAuth(
      type: authType,
      token: parameters['authToken'] as String?,
      username: parameters['username'] as String?,
      password: parameters['password'] as String?,
      apiKeyName: parameters['apiKeyName'] as String?,
      apiKeyValue: parameters['apiKeyValue'] as String?,
      apiKeyInHeader: parameters['apiKeyInHeader'] as bool? ?? true,
    );

    return ApiRequest(
      id: 'api-request',
      name: 'API Request',
      method: method,
      url: url,
      headers: headers,
      queryParams: queryParams,
      body: body,
      bodyType: bodyType,
      auth: authType == ApiAuthType.none ? null : auth,
    );
  }

  Map<String, String> _mapString(Object? value) {
    if (value == null) return const {};
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v.toString()));
    }
    return const {};
  }
}
