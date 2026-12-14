import '../../core/interfaces/execution_context.dart';
import '../../core/interfaces/keyword.dart';
import 'api_automation_engine.dart';

/// Registry of built-in API automation keywords.
final Map<String, Keyword> apiKeywords = {
  'api.sendRequest': _SendRequestKeyword(),
  'api.sendSavedRequest': _SendSavedRequestKeyword(),
  'api.verifyStatusCode': _VerifyStatusCodeKeyword(),
  'api.verifyResponseContains': _VerifyResponseContainsKeyword(),
  'api.verifyJsonPath': _VerifyJsonPathKeyword(),
  'api.setVariableFromResponse': _SetVariableFromResponseKeyword(),
};

ApiAutomationEngine _engine(ExecutionContext context) {
  final engine = context.getEngine('api');
  if (engine is! ApiAutomationEngine) {
    throw StateError('ApiAutomationEngine not registered');
  }
  return engine;
}

class _SendRequestKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'api.sendRequest';

  @override
  String get displayName => 'Send Request';

  @override
  String get category => 'API';

  @override
  String get description => 'Sends an HTTP request and stores the response.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'method',
          type: KeywordValueType.string,
          required: true,
          description: 'HTTP method: GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS',
          defaultValue: 'GET',
        ),
        KeywordParameter(
          name: 'url',
          type: KeywordValueType.string,
          required: true,
          description: 'Request URL',
        ),
        KeywordParameter(
          name: 'headers',
          type: KeywordValueType.map,
          required: false,
          description: 'Request headers as a map',
        ),
        KeywordParameter(
          name: 'queryParams',
          type: KeywordValueType.map,
          required: false,
          description: 'Query parameters as a map',
        ),
        KeywordParameter(
          name: 'body',
          type: KeywordValueType.string,
          required: false,
          description: 'Request body',
        ),
        KeywordParameter(
          name: 'bodyType',
          type: KeywordValueType.string,
          required: false,
          description: 'Body content type: none, json, xml, form, multipart, text',
          defaultValue: 'json',
        ),
        KeywordParameter(
          name: 'authType',
          type: KeywordValueType.string,
          required: false,
          description: 'Authentication type: none, bearer, basic, apiKey',
          defaultValue: 'none',
        ),
        KeywordParameter(
          name: 'authToken',
          type: KeywordValueType.string,
          required: false,
          description: 'Bearer token',
        ),
        KeywordParameter(
          name: 'username',
          type: KeywordValueType.string,
          required: false,
          description: 'Basic auth username',
        ),
        KeywordParameter(
          name: 'password',
          type: KeywordValueType.string,
          required: false,
          description: 'Basic auth password',
        ),
        KeywordParameter(
          name: 'apiKeyName',
          type: KeywordValueType.string,
          required: false,
          description: 'API key name',
        ),
        KeywordParameter(
          name: 'apiKeyValue',
          type: KeywordValueType.string,
          required: false,
          description: 'API key value',
        ),
        KeywordParameter(
          name: 'apiKeyInHeader',
          type: KeywordValueType.boolean,
          required: false,
          description: 'Send API key in header (true) or query (false)',
          defaultValue: true,
        ),
      ];

  @override
  KeywordValueType? get returnType => KeywordValueType.string;

  @override
  List<String> get supportedEngineIds => const ['api'];

  @override
  int get defaultTimeoutMs => 30000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute(id, arguments);
  }
}

class _SendSavedRequestKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'api.sendSavedRequest';

  @override
  String get displayName => 'Send Saved Request';

  @override
  String get category => 'API';

  @override
  String get description => 'Sends an API request saved in the API Client collection.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'requestId',
          type: KeywordValueType.string,
          required: true,
          description: 'ID of the saved API request',
        ),
      ];

  @override
  KeywordValueType? get returnType => KeywordValueType.string;

  @override
  List<String> get supportedEngineIds => const ['api'];

  @override
  int get defaultTimeoutMs => 30000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute(id, arguments);
  }
}

class _VerifyStatusCodeKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'api.verifyStatusCode';

  @override
  String get displayName => 'Verify Status Code';

  @override
  String get category => 'API';

  @override
  String get description => 'Verifies the status code of the last API response.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'expectedStatusCode',
          type: KeywordValueType.integer,
          required: true,
          description: 'Expected HTTP status code',
        ),
      ];

  @override
  KeywordValueType? get returnType => KeywordValueType.boolean;

  @override
  List<String> get supportedEngineIds => const ['api'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute(id, arguments);
  }
}

class _VerifyResponseContainsKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'api.verifyResponseContains';

  @override
  String get displayName => 'Verify Response Contains';

  @override
  String get category => 'API';

  @override
  String get description => 'Verifies the last response body contains a string.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'expectedText',
          type: KeywordValueType.string,
          required: true,
          description: 'Text expected to be present in the response body',
        ),
      ];

  @override
  KeywordValueType? get returnType => KeywordValueType.boolean;

  @override
  List<String> get supportedEngineIds => const ['api'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute(id, arguments);
  }
}

class _VerifyJsonPathKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'api.verifyJsonPath';

  @override
  String get displayName => 'Verify JSON Path';

  @override
  String get category => 'API';

  @override
  String get description => 'Verifies a JSON path value in the last response.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'jsonPath',
          type: KeywordValueType.string,
          required: true,
          description: 'JSONPath expression, e.g. \$.data[0].id',
        ),
        KeywordParameter(
          name: 'expectedValue',
          type: KeywordValueType.string,
          required: true,
          description: 'Expected value at the JSON path',
        ),
      ];

  @override
  KeywordValueType? get returnType => KeywordValueType.boolean;

  @override
  List<String> get supportedEngineIds => const ['api'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute(id, arguments);
  }
}

class _SetVariableFromResponseKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'api.setVariableFromResponse';

  @override
  String get displayName => 'Set Variable From Response';

  @override
  String get category => 'API';

  @override
  String get description => 'Extracts a value from the last response into a variable.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'variableName',
          type: KeywordValueType.string,
          required: true,
          description: 'Name of the variable to set',
        ),
        KeywordParameter(
          name: 'jsonPath',
          type: KeywordValueType.string,
          required: false,
          description: 'JSONPath expression; if omitted, stores the whole body',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['api'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute(id, arguments);
  }
}
