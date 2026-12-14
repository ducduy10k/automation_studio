import 'plugin_manifest.dart';

/// Runtime representation of a loaded plugin.
class LoadedPlugin {
  LoadedPlugin({
    required this.manifest,
    required this.directoryPath,
    this.handle,
    this.processId,
  });

  final PluginManifest manifest;
  final String directoryPath;

  /// For native plugins: the loaded dynamic library.
  final Object? handle;

  /// For Java plugins: the managed process ID.
  final String? processId;

  bool get isNative => manifest.type.name == 'native';
  bool get isJava => manifest.type.name == 'java';
  bool get isDart => manifest.type.name == 'dart';
}
