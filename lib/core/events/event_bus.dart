import 'dart:async';

/// A simple typed event bus for decoupled communication between layers.
///
/// Events are plain Dart objects. Listeners subscribe to a specific type.
class EventBus {
  final _controller = StreamController<Object>.broadcast();

  Stream<T> on<T>() {
    return _controller.stream.where((event) => event is T).cast<T>();
  }

  void emit(Object event) {
    if (_controller.isClosed) return;
    _controller.add(event);
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}

/// Base class for application events.
sealed class AppEvent {
  const AppEvent();
}

/// Emitted when a project is opened.
final class ProjectOpenedEvent extends AppEvent {
  const ProjectOpenedEvent({required this.projectPath});

  final String projectPath;
}

/// Emitted when a test run starts.
final class TestRunStartedEvent extends AppEvent {
  const TestRunStartedEvent({required this.runId});

  final String runId;
}

/// Emitted when a test run finishes.
final class TestRunFinishedEvent extends AppEvent {
  const TestRunFinishedEvent({
    required this.runId,
    required this.success,
  });

  final String runId;
  final bool success;
}

/// Emitted when a step starts executing.
final class StepRunStartedEvent extends AppEvent {
  const StepRunStartedEvent({
    required this.runId,
    required this.stepId,
    required this.keywordId,
  });

  final String runId;
  final String stepId;
  final String keywordId;
}

/// Emitted when a step finishes executing.
final class StepRunFinishedEvent extends AppEvent {
  const StepRunFinishedEvent({
    required this.runId,
    required this.stepId,
    required this.keywordId,
    required this.success,
    this.error,
  });

  final String runId;
  final String stepId;
  final String keywordId;
  final bool success;
  final String? error;
}

/// Emitted for human-readable log messages during a test run.
final class TestRunLogEvent extends AppEvent {
  const TestRunLogEvent({
    required this.runId,
    required this.level,
    required this.message,
    this.stepId,
    this.keywordId,
  });

  final String runId;
  final RunLogLevel level;
  final String message;
  final String? stepId;
  final String? keywordId;
}

enum RunLogLevel { info, success, warning, error }
