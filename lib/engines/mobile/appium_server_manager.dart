import 'package:logging/logging.dart' as logging;

import '../../../core/errors/failure.dart';
import '../../../core/process/process_manager.dart';

/// Manages the external Appium server process.
class AppiumServerManager {
  AppiumServerManager._();

  static final _logger = logging.Logger('AppiumServerManager');
  static String? _processId;

  /// Checks whether the Appium server is running on the given port.
  static Future<bool> isRunning({int port = 4723}) async {
    try {
      final result = await ProcessManager.run(
        'curl',
        ['-s', 'http://localhost:$port/status'],
        timeout: const Duration(seconds: 2),
      );
      return result.exitCode == 0;
    } on Exception {
      return false;
    }
  }

  /// Starts the Appium server if not already running.
  static Future<void> start({int port = 4723}) async {
    if (await isRunning(port: port)) return;

    try {
      _processId = await ProcessManager.start(
        executable: 'appium',
        arguments: ['--port', port.toString()],
        onStdout: (line) => _logger.info('[Appium] $line'),
        onStderr: (line) => _logger.warning('[Appium] $line'),
      );

      // Wait for server to become ready.
      final deadline = DateTime.now().add(const Duration(seconds: 30));
      while (DateTime.now().isBefore(deadline)) {
        if (await isRunning(port: port)) return;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }

      throw const ProcessFailure(
        message: 'Appium server did not start in time',
        code: 'APPIUM_START_TIMEOUT',
      );
    } on ProcessFailure {
      rethrow;
    } on Exception catch (e) {
      throw ProcessFailure(
        message: 'Failed to start Appium: $e',
        code: 'APPIUM_START_FAILED',
      );
    }
  }

  /// Stops the managed Appium server.
  static Future<void> stop() async {
    if (_processId != null) {
      await ProcessManager.kill(_processId!);
      _processId = null;
    }
  }
}
