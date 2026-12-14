import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

/// Supported HTTP methods.
enum ApiMethod { get, post, put, patch, delete, head, options }

/// Represents an API request in a collection.
class ApiRequest extends Equatable {
  const ApiRequest({
    required this.id,
    required this.name,
    required this.method,
    required this.url,
    this.headers = const {},
    this.queryParams = const {},
    this.body,
    this.bodyType = ApiBodyType.json,
    this.auth,
    this.variables = const {},
  });

  final String id;
  final String name;
  final ApiMethod method;
  final String url;
  final Map<String, String> headers;
  final Map<String, String> queryParams;
  final String? body;
  final ApiBodyType bodyType;
  final ApiAuth? auth;
  final Map<String, String> variables;

  factory ApiRequest.create({
    required String name,
    ApiMethod method = ApiMethod.get,
    String url = '',
  }) {
    return ApiRequest(
      id: const Uuid().v4(),
      name: name,
      method: method,
      url: url,
    );
  }

  ApiRequest copyWith({
    String? name,
    ApiMethod? method,
    String? url,
    Map<String, String>? headers,
    Map<String, String>? queryParams,
    String? body,
    ApiBodyType? bodyType,
    ApiAuth? auth,
    Map<String, String>? variables,
  }) {
    return ApiRequest(
      id: id,
      name: name ?? this.name,
      method: method ?? this.method,
      url: url ?? this.url,
      headers: headers ?? this.headers,
      queryParams: queryParams ?? this.queryParams,
      body: body ?? this.body,
      bodyType: bodyType ?? this.bodyType,
      auth: auth ?? this.auth,
      variables: variables ?? this.variables,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'method': method.name,
        'url': url,
        'headers': headers,
        'queryParams': queryParams,
        'body': body,
        'bodyType': bodyType.name,
        'auth': auth?.toJson(),
        'variables': variables,
      };

  factory ApiRequest.fromJson(Map<String, dynamic> json) => ApiRequest(
        id: json['id'] as String,
        name: json['name'] as String,
        method: ApiMethod.values.byName(json['method'] as String),
        url: json['url'] as String,
        headers: (json['headers'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v as String)) ??
            const {},
        queryParams: (json['queryParams'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v as String)) ??
            const {},
        body: json['body'] as String?,
        bodyType: ApiBodyType.values.byName(
          (json['bodyType'] as String?) ?? 'json',
        ),
        auth: json['auth'] == null
            ? null
            : ApiAuth.fromJson(json['auth'] as Map<String, dynamic>),
        variables: (json['variables'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v as String)) ??
            const {},
      );

  @override
  List<Object?> get props => [
        id,
        name,
        method,
        url,
        headers,
        queryParams,
        body,
        bodyType,
        auth,
        variables,
      ];
}

/// Request body content type.
enum ApiBodyType { none, json, xml, form, multipart, text }

/// API authentication configuration.
class ApiAuth extends Equatable {
  const ApiAuth({
    required this.type,
    this.token,
    this.username,
    this.password,
    this.apiKeyName,
    this.apiKeyValue,
    this.apiKeyInHeader = true,
  });

  final ApiAuthType type;
  final String? token;
  final String? username;
  final String? password;
  final String? apiKeyName;
  final String? apiKeyValue;
  final bool apiKeyInHeader;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'token': token,
        'username': username,
        'password': password,
        'apiKeyName': apiKeyName,
        'apiKeyValue': apiKeyValue,
        'apiKeyInHeader': apiKeyInHeader,
      };

  factory ApiAuth.fromJson(Map<String, dynamic> json) => ApiAuth(
        type: ApiAuthType.values.byName(json['type'] as String),
        token: json['token'] as String?,
        username: json['username'] as String?,
        password: json['password'] as String?,
        apiKeyName: json['apiKeyName'] as String?,
        apiKeyValue: json['apiKeyValue'] as String?,
        apiKeyInHeader: (json['apiKeyInHeader'] as bool?) ?? true,
      );

  @override
  List<Object?> get props => [
        type,
        token,
        username,
        password,
        apiKeyName,
        apiKeyValue,
        apiKeyInHeader,
      ];
}

enum ApiAuthType { none, bearer, basic, apiKey }
