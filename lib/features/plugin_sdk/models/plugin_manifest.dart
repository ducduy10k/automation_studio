import 'plugin_type.dart';

/// Manifest describing a plugin distributed as a folder or archive.
class PluginManifest {
  const PluginManifest({
    required this.id,
    required this.name,
    required this.version,
    required this.type,
    this.description,
    this.author,
    this.entryPoint,
    this.mainClass,
    this.keywords = const [],
    this.config = const {},
  });

  final String id;
  final String name;
  final String version;
  final PluginType type;
  final String? description;
  final String? author;

  /// For native plugins: relative path to the shared library.
  /// For Java plugins: relative path to the .jar file.
  /// For Dart plugins: relative path to the main .dart file.
  final String? entryPoint;

  /// For Java plugins: fully qualified main class name.
  final String? mainClass;

  /// Keywords contributed by this plugin.
  final List<PluginKeywordManifest> keywords;

  /// Arbitrary plugin configuration.
  final Map<String, dynamic> config;

  factory PluginManifest.fromJson(Map<String, dynamic> json) {
    return PluginManifest(
      id: json['id'] as String,
      name: json['name'] as String,
      version: json['version'] as String,
      type: PluginType.values.byName(json['type'] as String),
      description: json['description'] as String?,
      author: json['author'] as String?,
      entryPoint: json['entryPoint'] as String?,
      mainClass: json['mainClass'] as String?,
      keywords: (json['keywords'] as List<dynamic>?)
              ?.map((e) => PluginKeywordManifest.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      config: (json['config'] as Map<String, dynamic>?)?.cast<String, dynamic>() ??
          const {},
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'version': version,
        'type': type.name,
        'description': description,
        'author': author,
        'entryPoint': entryPoint,
        'mainClass': mainClass,
        'keywords': keywords.map((k) => k.toJson()).toList(),
        'config': config,
      };
}

/// Description of a keyword contributed by a plugin.
class PluginKeywordManifest {
  const PluginKeywordManifest({
    required this.id,
    required this.displayName,
    required this.category,
    this.description,
    this.parameters = const [],
    this.returnType,
    this.defaultTimeoutMs = 10000,
    this.requiresObject = false,
  });

  final String id;
  final String displayName;
  final String category;
  final String? description;
  final List<PluginKeywordParameterManifest> parameters;
  final String? returnType;
  final int defaultTimeoutMs;
  final bool requiresObject;

  factory PluginKeywordManifest.fromJson(Map<String, dynamic> json) {
    return PluginKeywordManifest(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      category: json['category'] as String,
      description: json['description'] as String?,
      parameters: (json['parameters'] as List<dynamic>?)
              ?.map((e) => PluginKeywordParameterManifest.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      returnType: json['returnType'] as String?,
      defaultTimeoutMs: (json['defaultTimeoutMs'] as int?) ?? 10000,
      requiresObject: (json['requiresObject'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'category': category,
        'description': description,
        'parameters': parameters.map((p) => p.toJson()).toList(),
        'returnType': returnType,
        'defaultTimeoutMs': defaultTimeoutMs,
        'requiresObject': requiresObject,
      };
}

/// Description of a plugin keyword parameter.
class PluginKeywordParameterManifest {
  const PluginKeywordParameterManifest({
    required this.name,
    required this.type,
    required this.required,
    this.displayName,
    this.description,
    this.defaultValue,
  });

  final String name;
  final String type;
  final bool required;
  final String? displayName;
  final String? description;
  final dynamic defaultValue;

  factory PluginKeywordParameterManifest.fromJson(Map<String, dynamic> json) {
    return PluginKeywordParameterManifest(
      name: json['name'] as String,
      type: json['type'] as String,
      required: json['required'] as bool,
      displayName: json['displayName'] as String?,
      description: json['description'] as String?,
      defaultValue: json['defaultValue'],
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        'required': required,
        'displayName': displayName,
        'description': description,
        'defaultValue': defaultValue,
      };
}
