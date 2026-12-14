import 'execution_context.dart';

/// Definition of a keyword that can be executed by an automation engine.
abstract interface class Keyword {
  /// Unique identifier within a namespace, e.g. `web.openBrowser`.
  String get id;

  /// Display name shown in the UI.
  String get displayName;

  /// Keyword category / namespace.
  String get category;

  /// Human-readable description.
  String get description;

  /// Parameter definitions.
  List<KeywordParameter> get parameters;

  /// Return type, or null for void.
  KeywordValueType? get returnType;

  /// IDs of engines that support this keyword.
  List<String> get supportedEngineIds;

  /// Default timeout in milliseconds.
  int get defaultTimeoutMs;

  /// Whether this keyword requires a test object from the object repository.
  bool get requiresObject;

  /// Executes the keyword within the provided context.
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  );
}

/// Definition of a keyword parameter.
final class KeywordParameter {
  const KeywordParameter({
    required this.name,
    required this.type,
    required this.required,
    this.displayName,
    this.description,
    this.defaultValue,
  });

  final String name;
  final KeywordValueType type;
  final bool required;
  final String? displayName;
  final String? description;
  final Object? defaultValue;
}

/// Supported keyword value types.
enum KeywordValueType {
  string,
  integer,
  number,
  boolean,
  object,
  list,
  map,
  any,
}

/// Default implementations for [Keyword] getters.
///
/// Classes that implement [Keyword] can mix this in to avoid boilerplate for
/// flags that default to false.
mixin KeywordDefaults implements Keyword {
  @override
  bool get requiresObject => false;
}
