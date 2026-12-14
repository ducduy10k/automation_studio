import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart' as logging;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/process/process_manager.dart';
import '../models/loaded_plugin.dart';
import '../models/plugin_manifest.dart';

/// Exception thrown when a Java plugin cannot be started or communicated with.
class JavaPluginException implements Exception {
  JavaPluginException(this.message);

  final String message;

  @override
  String toString() => 'JavaPluginException: $message';
}

/// Manages a Java plugin running in a separate JVM process.
class JavaPluginRunner {
  JavaPluginRunner._();

  static final _logger = logging.Logger('JavaPluginRunner');
  static final _pendingResponses = <String, Completer<Map<String, dynamic>>>{};
  static const _uuid = Uuid();

  /// Starts the JVM for the given Java plugin and returns a [LoadedPlugin].
  static Future<LoadedPlugin> start(
    PluginManifest manifest,
    String pluginDirectory,
  ) async {
    final entryPoint = manifest.entryPoint;
    if (entryPoint == null || entryPoint.isEmpty) {
      throw JavaPluginException('Java plugin ${manifest.id} has no entryPoint');
    }

    final jarPath = p.join(pluginDirectory, entryPoint);
    final jarFile = File(jarPath);
    if (!await jarFile.exists()) {
      throw JavaPluginException('JAR file not found: $jarPath');
    }

    final mainClass = manifest.mainClass;
    final arguments = mainClass != null && mainClass.isNotEmpty
        ? ['-cp', jarPath, mainClass]
        : ['-jar', jarPath];

    final processId = await ProcessManager.start(
      executable: 'java',
      arguments: arguments,
      onStdout: (line) => _handleLine(manifest.id, line),
      onStderr: (line) => _logger.warning('[${manifest.id}] $line'),
      onExit: (_) => _cleanup(manifest.id),
    );

    // Give the JVM a moment to start.
    await Future<void>.delayed(const Duration(milliseconds: 500));

    return LoadedPlugin(
      manifest: manifest,
      directoryPath: pluginDirectory,
      processId: processId,
    );
  }

  /// Sends a request to the Java plugin and waits for a response.
  static Future<Map<String, dynamic>> invoke(
    LoadedPlugin plugin,
    String method, {
    Map<String, dynamic>? params,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final processId = plugin.processId;
    if (processId == null) {
      throw JavaPluginException('Java plugin ${plugin.manifest.id} is not running');
    }

    final id = _uuid.v4();
    final completer = Completer<Map<String, dynamic>>();
    _pendingResponses[id] = completer;

    final payload = {
      'jsonrpc': '2.0',
      'id': id,
      'method': method,
      'params': params ?? {},
    };

    await ProcessManager.sendInput(processId, jsonEncode(payload));

    try {
      final response = await completer.future.timeout(timeout);
      if (response.containsKey('error')) {
        throw JavaPluginException(response['error'].toString());
      }
      return (response['result'] as Map<String, dynamic>?) ?? {};
    } on TimeoutException {
      _pendingResponses.remove(id);
      throw JavaPluginException('Java plugin call timed out');
    }
  }

  /// Stops the Java plugin process.
  static Future<void> stop(LoadedPlugin plugin) async {
    final processId = plugin.processId;
    if (processId == null) return;
    await ProcessManager.kill(processId);
    _cleanup(plugin.manifest.id);
  }

  static void _handleLine(String pluginId, String line) {
    if (line.trim().isEmpty) return;
    try {
      final json = jsonDecode(line) as Map<String, dynamic>;
      final id = json['id'] as String?;
      if (id == null) return;
      final completer = _pendingResponses.remove(id);
      if (completer != null && !completer.isCompleted) {
        completer.complete(json);
      }
    } on Exception {
      // Ignore non-JSON lines.
    }
  }

  static void _cleanup(String pluginId) {
    for (final entry in _pendingResponses.entries.toList()) {
      if (entry.key.startsWith(pluginId)) {
        entry.value.completeError(JavaPluginException('Plugin $pluginId stopped'));
      }
    }
  }
}
