import 'dart:developer' as developer;

import 'package:logging/logging.dart' as logging;

/// Structured logging facade.
///
/// Wraps the `logging` package to provide a consistent interface
/// and to make it easy to swap implementations later.
class AppLogger {
  AppLogger._();

  static final _logger = logging.Logger('AutomationStudio');

  static void initialize() {
    logging.hierarchicalLoggingEnabled = true;
    logging.Logger.root.level = logging.Level.ALL;
    logging.Logger.root.onRecord.listen((record) {
      final message = '[${record.level.name}] ${record.loggerName}: '
          '${record.time}: ${record.message}';
      if (record.level >= logging.Level.SEVERE) {
        developer.log(message, name: record.loggerName, error: record.error);
      } else {
        developer.log(message, name: record.loggerName);
      }
    });
  }

  static void debug(String message, {Object? extra}) {
    _logger.fine(message, extra);
  }

  static void info(String message, {Object? extra}) {
    _logger.info(message, extra);
  }

  static void warning(String message, {Object? error, StackTrace? stackTrace}) {
    _logger.warning(message, error, stackTrace);
  }

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _logger.severe(message, error, stackTrace);
  }
}
