import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart' as logging;
import 'package:uuid/uuid.dart';

import '../errors/failure.dart';

/// Result of a finished external process.
class ProcessResult {
  const ProcessResult({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });

  final int exitCode;
  final String stdout;
  final String stderr;
}

/// Manages external processes used by automation engines and tools.
class ProcessManager {
  ProcessManager._();

  static final _logger = logging.Logger('ProcessManager');
  static final _runningProcesses = <String, Process>{};
  static const _uuid = Uuid();

  /// Starts a long-running process and returns a unique process ID.
  ///
  /// Stream callbacks receive stdout and stderr lines in real-time.
  static Future<String> start({
    required String executable,
    required List<String> arguments,
    String? workingDirectory,
    Map<String, String>? environment,
    void Function(String line)? onStdout,
    void Function(String line)? onStderr,
    void Function(int exitCode)? onExit,
  }) async {
    final processId = _uuid.v4();
    _logger.info('Starting process $processId: $executable ${arguments.join(' ')}');

    try {
      final process = await Process.start(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        runInShell: false,
      );

      _runningProcesses[processId] = process;

      process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        onStdout?.call(line);
      });

      process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        onStderr?.call(line);
      });

      unawaited(
        process.exitCode.then((exitCode) {
          _runningProcesses.remove(processId);
          _logger.info('Process $processId exited with code $exitCode');
          onExit?.call(exitCode);
        }),
      );

      return processId;
    } on ProcessException catch (e) {
      throw ProcessFailure(
        message: 'Failed to start process: $e',
        details: e,
      );
    }
  }

  /// Returns the raw [Process] for the given ID, or null if not tracked.
  static Process? getProcess(String processId) => _runningProcesses[processId];

  /// Writes a line to the stdin of a tracked process.
  static Future<void> sendInput(String processId, String line) async {
    final process = _runningProcesses[processId];
    if (process == null) return;
    process.stdin.writeln(line);
    await process.stdin.flush();
  }

  /// Kills a running process by ID.
  static Future<bool> kill(String processId) async {
    final process = _runningProcesses[processId];
    if (process == null) return false;

    final killed = process.kill(ProcessSignal.sigterm);
    _logger.info('Kill signal sent to process $processId: $killed');
    return killed;
  }

  /// Runs a short-lived command and returns its complete output.
  static Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    _logger.info('Running command: $executable ${arguments.join(' ')}');

    try {
      final result = await Process.run(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        runInShell: false,
      ).timeout(timeout);

      return ProcessResult(
        exitCode: result.exitCode,
        stdout: result.stdout.toString(),
        stderr: result.stderr.toString(),
      );
    } on TimeoutException {
      throw const ProcessFailure(
        message: 'Command timed out',
        code: 'PROCESS_TIMEOUT',
      );
    } on ProcessException catch (e) {
      throw ProcessFailure(
        message: 'Failed to run command: $e',
        details: e,
      );
    }
  }

  /// Kills all tracked processes. Should be called on app shutdown.
  static Future<void> dispose() async {
    for (final entry in _runningProcesses.entries.toList()) {
      entry.value.kill(ProcessSignal.sigkill);
    }
    _runningProcesses.clear();
  }
}
