import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/plugin_manifest.dart';

/// Discovers plugins in the global and project-specific plugin directories.
class PluginDiscoveryService {
  PluginDiscoveryService._();

  /// Returns the global plugin directory inside the app documents folder.
  static Future<Directory> getGlobalPluginDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(documents.path, 'AutomationStudio', 'Plugins'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Returns the plugin directory for a project.
  static Directory getProjectPluginDirectory(String projectPath) {
    return Directory(p.join(projectPath, 'Plugins'));
  }

  /// Scans all configured directories and returns valid plugin manifests.
  static Future<List<PluginManifest>> discoverAll({String? projectPath}) async {
    final manifests = <PluginManifest>[];
    final seen = <String>{};

    final globalDir = await getGlobalPluginDirectory();
    manifests.addAll(await _discoverInDirectory(globalDir.path, seen));

    if (projectPath != null && projectPath.isNotEmpty) {
      final projectDir = getProjectPluginDirectory(projectPath);
      if (await projectDir.exists()) {
        manifests.addAll(await _discoverInDirectory(projectDir.path, seen));
      }
    }

    return manifests;
  }

  static Future<List<PluginManifest>> _discoverInDirectory(
    String directoryPath,
    Set<String> seen,
  ) async {
    final manifests = <PluginManifest>[];
    final dir = Directory(directoryPath);
    if (!await dir.exists()) return manifests;

    await for (final entity in dir.list()) {
      if (entity is! Directory) continue;
      final manifestFile = File(p.join(entity.path, 'plugin.json'));
      if (!await manifestFile.exists()) continue;

      try {
        final content = await manifestFile.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        final manifest = PluginManifest.fromJson(json);
        if (seen.add(manifest.id)) {
          manifests.add(manifest);
        }
      } on Exception {
        // Skip invalid plugin folders.
      }
    }

    return manifests;
  }

  /// Reads the manifest from a plugin folder.
  static Future<PluginManifest?> readManifest(String pluginDirectory) async {
    final file = File(p.join(pluginDirectory, 'plugin.json'));
    if (!await file.exists()) return null;
    try {
      final content = await file.readAsString();
      return PluginManifest.fromJson(jsonDecode(content) as Map<String, dynamic>);
    } on Exception {
      return null;
    }
  }
}
