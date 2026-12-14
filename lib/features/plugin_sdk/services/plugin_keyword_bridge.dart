import '../../../core/errors/failure.dart';
import '../../../core/interfaces/execution_context.dart';
import '../../../core/interfaces/keyword.dart';
import '../models/plugin_manifest.dart';
import '../models/plugin_type.dart';
import 'dart_plugin_runner.dart';
import 'native_plugin_loader.dart';

/// Bridges plugin-contributed keywords to the keyword registry.
class PluginKeywordBridge {
  PluginKeywordBridge._();

  /// Creates keyword instances from a plugin manifest.
  static List<Keyword> createKeywords(
    PluginManifest manifest,
    String pluginDirectory,
  ) {
    return manifest.keywords
        .map((k) => _PluginKeyword(manifest, k, pluginDirectory))
        .toList();
  }
}

class _PluginKeyword with KeywordDefaults implements Keyword {
  _PluginKeyword(this._manifest, this._keywordManifest, this._pluginDirectory);

  final PluginManifest _manifest;
  final PluginKeywordManifest _keywordManifest;
  final String _pluginDirectory;

  @override
  String get id => _keywordManifest.id;

  @override
  String get displayName => _keywordManifest.displayName;

  @override
  String get category => _keywordManifest.category;

  @override
  String get description => _keywordManifest.description ?? '';

  @override
  List<KeywordParameter> get parameters => _keywordManifest.parameters
      .map(
        (p) => KeywordParameter(
          name: p.name,
          type: _parseType(p.type),
          required: p.required,
          description: p.description,
          defaultValue: p.defaultValue,
        ),
      )
      .toList();

  @override
  KeywordValueType? get returnType => _keywordManifest.returnType == null
      ? null
      : _parseType(_keywordManifest.returnType);

  @override
  List<String> get supportedEngineIds => const ['plugin'];

  @override
  int get defaultTimeoutMs => _keywordManifest.defaultTimeoutMs;

  @override
  bool get requiresObject => _keywordManifest.requiresObject;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    switch (_manifest.type) {
      case PluginType.java:
        // For Java plugins we expect the plugin to be loaded already.
        // In a real implementation the provider keeps the LoadedPlugin map.
        throw UnsupportedError(
          'Java plugin keyword execution requires a loaded plugin instance. '
          'Load the plugin first through the Plugin Manager.',
        );
      case PluginType.native:
        NativePluginLoader.load(_manifest, _pluginDirectory);
        throw UnsupportedError(
          'Native plugin keyword execution requires FFI binding definitions.',
        );
      case PluginType.dart:
        return await DartPluginRunner.invoke(
          _manifest.id,
          id,
          arguments,
        );
    }
  }

  static KeywordValueType _parseType(String? value) {
    if (value == null) return KeywordValueType.any;
    try {
      return KeywordValueType.values.byName(value);
    } on ArgumentError {
      return KeywordValueType.any;
    }
  }
}
