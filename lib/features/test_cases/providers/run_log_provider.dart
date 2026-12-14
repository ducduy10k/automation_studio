import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart';

import '../../../core/events/event_bus.dart';

/// A single line in the run log panel.
@immutable
class RunLogEntry {
  const RunLogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
    this.stepId,
    this.keywordId,
  });

  final DateTime timestamp;
  final RunLogLevel level;
  final String message;
  final String? stepId;
  final String? keywordId;

  RunLogEntry copyWith({
    DateTime? timestamp,
    RunLogLevel? level,
    String? message,
    String? stepId,
    String? keywordId,
  }) {
    return RunLogEntry(
      timestamp: timestamp ?? this.timestamp,
      level: level ?? this.level,
      message: message ?? this.message,
      stepId: stepId ?? this.stepId,
      keywordId: keywordId ?? this.keywordId,
    );
  }
}

/// Provider for the run log shown while executing a test case.
final currentRunLogProvider =
    StateNotifierProvider<RunLogNotifier, List<RunLogEntry>>((ref) {
  return RunLogNotifier();
});

class RunLogNotifier extends StateNotifier<List<RunLogEntry>> {
  RunLogNotifier() : super(const []);

  void clear() => state = const [];

  void add(RunLogLevel level, String message, {String? stepId, String? keywordId}) {
    state = [
      ...state,
      RunLogEntry(
        timestamp: DateTime.now(),
        level: level,
        message: message,
        stepId: stepId,
        keywordId: keywordId,
      ),
    ];
  }

  void info(String message, {String? stepId, String? keywordId}) =>
      add(RunLogLevel.info, message, stepId: stepId, keywordId: keywordId);

  void success(String message, {String? stepId, String? keywordId}) =>
      add(RunLogLevel.success, message, stepId: stepId, keywordId: keywordId);

  void warning(String message, {String? stepId, String? keywordId}) =>
      add(RunLogLevel.warning, message, stepId: stepId, keywordId: keywordId);

  void error(String message, {String? stepId, String? keywordId}) =>
      add(RunLogLevel.error, message, stepId: stepId, keywordId: keywordId);
}
