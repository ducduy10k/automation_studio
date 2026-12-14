import 'dart:convert';
import 'dart:io';

/// Minimal Automation Studio Dart plugin for JWT processing.
///
/// Reads JSON requests from stdin, one per line, and writes JSON responses to
/// stdout. This keeps the plugin isolated from the IDE process and lets it
/// have its own dependencies.
void main() {
  stdin
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen(_handleLine, onDone: () {
    exit(0);
  });
}

void _handleLine(String line) {
  try {
    final request = jsonDecode(line) as Map<String, dynamic>;
    final id = request['id']?.toString() ?? '';
    final keyword = request['keyword']?.toString() ?? '';
    final arguments = (request['arguments'] as Map<String, dynamic>?) ?? {};

    final result = _executeKeyword(keyword, arguments);
    _sendResponse({'id': id, 'result': result});
  } on Exception catch (e) {
    _sendResponse({'id': '', 'error': e.toString()});
  }
}

void _sendResponse(Map<String, dynamic> response) {
  stdout.writeln(jsonEncode(response));
}

Object? _executeKeyword(String keyword, Map<String, dynamic> arguments) {
  switch (keyword) {
    case 'Jwt.decode':
      final token = _requireString(arguments, 'token');
      return _decodeJwt(token);
    case 'Jwt.isExpired':
      final token = _requireString(arguments, 'token');
      return _isExpired(token);
    case 'Jwt.getClaim':
      final token = _requireString(arguments, 'token');
      final claim = _requireString(arguments, 'claim');
      return _getClaim(token, claim);
    default:
      throw Exception('Unknown keyword: $keyword');
  }
}

String _requireString(Map<String, dynamic> arguments, String name) {
  final value = arguments[name];
  if (value == null || value.toString().isEmpty) {
    throw Exception('$name is required');
  }
  return value.toString();
}

Map<String, dynamic> _decodeJwt(String token) {
  final parts = token.split('.');
  if (parts.length != 3) {
    throw Exception('Invalid JWT: expected 3 parts, got ${parts.length}');
  }

  final header = _jsonFromBase64Url(parts[0]);
  final payload = _jsonFromBase64Url(parts[1]);

  return {
    'header': header,
    'payload': payload,
    'signature': parts[2],
  };
}

bool _isExpired(String token) {
  final payload = _payload(token);
  final exp = payload['exp'];
  if (exp == null) return false;

  final expSeconds = exp is int ? exp : int.tryParse(exp.toString());
  if (expSeconds == null) return false;

  final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  return nowSeconds >= expSeconds;
}

String _getClaim(String token, String claim) {
  final payload = _payload(token);
  final value = payload[claim];
  if (value == null) {
    throw Exception('Claim "$claim" not found in JWT payload');
  }
  return value.toString();
}

Map<String, dynamic> _payload(String token) {
  final decoded = _decodeJwt(token);
  return decoded['payload'] as Map<String, dynamic>;
}

Map<String, dynamic> _jsonFromBase64Url(String input) {
  final normalized = _normalizeBase64Url(input);
  final bytes = base64Decode(normalized);
  final text = utf8.decode(bytes);
  return jsonDecode(text) as Map<String, dynamic>;
}

String _normalizeBase64Url(String input) {
  var normalized = input.replaceAll('-', '+').replaceAll('_', '/');
  switch (normalized.length % 4) {
    case 2:
      normalized += '==';
    case 3:
      normalized += '=';
  }
  return normalized;
}
