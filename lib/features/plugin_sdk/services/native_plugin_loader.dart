import 'dart:ffi';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/loaded_plugin.dart';
import '../models/plugin_manifest.dart';

/// Exception thrown when a native plugin cannot be loaded.
class NativePluginException implements Exception {
  NativePluginException(this.message);

  final String message;

  @override
  String toString() => 'NativePluginException: $message';
}

/// Loads native shared libraries that expose a C-compatible ABI.
class NativePluginLoader {
  NativePluginLoader._();

  /// Loads a native plugin described by [manifest] from [pluginDirectory].
  static DynamicLibrary load(PluginManifest manifest, String pluginDirectory) {
    final entryPoint = manifest.entryPoint;
    if (entryPoint == null || entryPoint.isEmpty) {
      throw NativePluginException('Native plugin ${manifest.id} has no entryPoint');
    }

    final libraryPath = p.join(pluginDirectory, entryPoint);
    final file = File(libraryPath);
    if (!file.existsSync()) {
      throw NativePluginException('Native library not found: $libraryPath');
    }

    return DynamicLibrary.open(libraryPath);
  }

  /// Creates a [LoadedPlugin] for a successfully opened native library.
  static LoadedPlugin loaded(
    PluginManifest manifest,
    String pluginDirectory,
    DynamicLibrary library,
  ) {
    return LoadedPlugin(
      manifest: manifest,
      directoryPath: pluginDirectory,
      handle: library,
    );
  }
}
