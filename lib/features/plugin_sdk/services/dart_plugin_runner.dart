import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart' as logging;
import 'package:path/path.dart' as p;

import '../models/plugin_manifest.dart';

/// Exception thrown when a Dart plugin cannot be loaded or invoked.
class DartPluginException implements Exception {
  DartPluginException(this.message);

  final String message;

  @override
  String toString() => 'DartPluginException: $message';
}

/// A running Dart plugin process communicated with via stdin/stdout JSON lines.
class DartPluginProcess {
  DartPluginProcess({
    required this.process,
    required this.manifest,
  }) {
    _stdoutSub = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_onStdout);
    _stderrSub = process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_onStderr);
    process.exitCode.then(_onExit);
  }

  final Process process;
  final PluginManifest manifest;
  final _logger = logging.Logger('DartPluginProcess');

  final _pending = <String, Completer<Map<String, dynamic>>>{};
  var _requestId = 0;
  StreamSubscription<String>? _stdoutSub;
  StreamSubscription<String>? _stderrSub;
  bool _disposed = false;

  /// Sends a keyword invocation to the plugin and waits for the result.
  Future<Object?> invoke(String keywordId, Map<String, Object?> arguments) async {
    if (_disposed) {
      throw DartPluginException('Plugin ${manifest.id} process is not running');
    }

    final id = '${++_requestId}';
    final request = <String, dynamic>{
      'id': id,
      'keyword': keywordId,
      'arguments': arguments,
    };

    final completer = Completer<Map<String, dynamic>>();
    _pending[id] = completer;

    final payload = jsonEncode(request);
    _logger.fine('Invoke $keywordId: $payload');
    process.stdin.writeln(payload);
    await process.stdin.flush();

    try {
      final response = await completer.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          _pending.remove(id);
          throw DartPluginException('Keyword $keywordId timed out');
        },
      );

      if (response.containsKey('error')) {
        throw DartPluginException(response['error'].toString());
      }
      return response['result'];
    } on DartPluginException {
      rethrow;
    } on Exception catch (e) {
      throw DartPluginException('Failed to invoke $keywordId: $e');
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _stdoutSub?.cancel();
    await _stderrSub?.cancel();
    process.kill();
  }

  void _onStdout(String line) {
    _logger.fine('plugin stdout: $line');
    try {
      final json = jsonDecode(line) as Map<String, dynamic>;
      final id = json['id']?.toString();
      if (id == null) return;
      final completer = _pending.remove(id);
      if (completer != null && !completer.isCompleted) {
        completer.complete(json);
      }
    } on Exception catch (e) {
      _logger.warning('Failed to parse plugin stdout line: $e');
    }
  }

  void _onStderr(String line) {
    _logger.warning('plugin stderr: $line');
  }

  void _onExit(int code) {
    _logger.info('Plugin ${manifest.id} exited with code $code');
    _disposed = true;
    for (final completer in _pending.values) {
      if (!completer.isCompleted) {
        completer.completeError(
          DartPluginException('Plugin process exited with code $code'),
        );
      }
    }
    _pending.clear();
  }
}

/// Manages running Dart plugins as external processes.
class DartPluginRunner {
  DartPluginRunner._();

  static final _logger = logging.Logger('DartPluginRunner');
  static final _processes = <String, DartPluginProcess>{};

  /// Starts the Dart plugin process.
  static Future<DartPluginProcess> start(
    PluginManifest manifest,
    String directoryPath,
  ) async {
    await stop(manifest.id);

    final entryPoint = manifest.entryPoint;
    if (entryPoint == null || entryPoint.isEmpty) {
      throw DartPluginException('Dart plugin ${manifest.id} has no entryPoint');
    }

    final dartExecutable = await _findDartExecutable();
    final entryPath = p.join(directoryPath, entryPoint);
    if (!File(entryPath).existsSync()) {
      throw DartPluginException('Dart plugin entry point not found: $entryPath');
    }

    _logger.info('Starting Dart plugin ${manifest.id}: $dartExecutable run $entryPoint');

    final process = await Process.start(
      dartExecutable,
      ['run', entryPoint],
      workingDirectory: directoryPath,
      runInShell: false,
    );

    final pluginProcess = DartPluginProcess(process: process, manifest: manifest);
    _processes[manifest.id] = pluginProcess;
    return pluginProcess;
  }

  /// Invokes a keyword on a running Dart plugin.
  static Future<Object?> invoke(
    String pluginId,
    String keywordId,
    Map<String, Object?> arguments,
  ) async {
    final process = _processes[pluginId];
    if (process == null) {
      throw DartPluginException('Dart plugin $pluginId is not loaded');
    }
    return process.invoke(keywordId, arguments);
  }

  /// Stops a running Dart plugin.
  static Future<void> stop(String pluginId) async {
    final process = _processes.remove(pluginId);
    if (process != null) {
      await process.dispose();
    }
  }

  static Future<String> _findDartExecutable() async {
    // Prefer the Dart SDK bundled with Flutter.
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null && flutterRoot.isNotEmpty) {
      final bundled = p.join(flutterRoot, 'bin', 'dart');
      if (File(bundled).existsSync()) return bundled;
    }

    // Fallback to PATH.
    try {
      final result = await Process.run('which', ['dart'], runInShell: false);
      if (result.exitCode == 0) {
        final path = result.stdout.toString().trim();
        if (path.isNotEmpty) return path;
      }
    } on Exception {
      // ignore
    }

    // Final fallback: assume `dart` is on PATH.
    return 'dart';
  }
}
