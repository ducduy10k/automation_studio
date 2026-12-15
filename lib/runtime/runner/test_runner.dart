import 'dart:async';

import 'package:logging/logging.dart' as logging;
import 'package:uuid/uuid.dart';

import '../../core/errors/failure.dart';
import '../../features/devices/models/device_info.dart';
import '../../core/events/event_bus.dart';
import '../../core/interfaces/test_case.dart';
import '../../engines/mobile/appium_server_manager.dart';
import '../../features/object_repository/models/test_object.dart';
import '../generators/groovy_code_generator.dart';
import 'groovy_test_runner.dart';

/// Result of a single test case execution.
class TestRunResult {
  const TestRunResult({
    required this.runId,
    required this.testCaseId,
    required this.success,
    required this.stepResults,
    this.duration,
    this.error,
  });

  final String runId;
  final String testCaseId;
  final bool success;
  final List<StepRunResult> stepResults;
  final Duration? duration;
  final Failure? error;
}

/// Result of a single step execution.
class StepRunResult {
  const StepRunResult({
    required this.stepId,
    required this.keywordId,
    required this.success,
    this.duration,
    this.error,
    this.output,
  });

  final String stepId;
  final String keywordId;
  final bool success;
  final Duration? duration;
  final Failure? error;
  final Object? output;
}

/// Orchestrates test execution by delegating to the Groovy/Java runner.
///
/// Flutter only controls the UI and project state; the actual automation
/// keywords are executed inside the Groovy runtime. Keyword-driven test cases
/// are transpiled to Groovy scripts on the fly by [GroovyCodeGenerator].
class TestRunner {
  TestRunner({
    required this.eventBus,
    this.projectPath,
    this.appiumPort = 4723,
  });

  final EventBus eventBus;
  final String? projectPath;

  /// Port used to connect to / auto-start the local Appium server.
  final int appiumPort;
  final _logger = logging.Logger('TestRunner');

  /// Runs a single test case through the Groovy runner.
  ///
  /// Keyword-driven test cases are first converted to Groovy source. Groovy
  /// test cases are executed as-is.
  Future<TestRunResult> runTestCase(
    TestCase testCase, {
    String? profile,
    String? platform,
    Map<String, Object?>? variables,
    Map<String, TestObject>? objectRepository,
    DeviceInfo? selectedDevice,
  }) async {
    final runId = const Uuid().v4();
    final stopwatch = Stopwatch()..start();

    eventBus.emit(TestRunStartedEvent(runId: runId));
    eventBus.emit(TestRunLogEvent(
      runId: runId,
      level: RunLogLevel.info,
      message: 'Starting test run for "${testCase.name}"',
    ));
    _logger.info('Starting test run $runId for ${testCase.name}');

    try {
      final groovyTestCase = _toGroovyTestCase(
        testCase,
        objectRepository,
        platform,
      );
      return await _runGroovyTestCase(
        groovyTestCase,
        objectRepository,
        variables,
        profile,
        platform,
        runId,
        stopwatch,
        selectedDevice,
      );
    } on Failure catch (e) {
      stopwatch.stop();
      eventBus.emit(TestRunFinishedEvent(runId: runId, success: false));
      eventBus.emit(TestRunLogEvent(
        runId: runId,
        level: RunLogLevel.error,
        message: 'Test run failed: ${e.message}',
      ));
      _logger.warning('Test run $runId failed: ${e.message}');
      return TestRunResult(
        runId: runId,
        testCaseId: testCase.id,
        success: false,
        stepResults: const [],
        duration: stopwatch.elapsed,
        error: e,
      );
    } on Exception catch (e) {
      stopwatch.stop();
      eventBus.emit(TestRunFinishedEvent(runId: runId, success: false));
      eventBus.emit(TestRunLogEvent(
        runId: runId,
        level: RunLogLevel.error,
        message: 'Test run failed: $e',
      ));
      _logger.warning('Test run $runId failed: $e');
      return TestRunResult(
        runId: runId,
        testCaseId: testCase.id,
        success: false,
        stepResults: const [],
        duration: stopwatch.elapsed,
        error: InternalFailure(message: e.toString()),
      );
    }
  }

  /// Converts a keyword-driven test case into a Groovy test case.
  ///
  /// If [testCase] is already a Groovy script, it is returned unchanged.
  TestCase _toGroovyTestCase(
    TestCase testCase,
    Map<String, TestObject>? objectRepository,
    String? platform,
  ) {
    if (testCase.scriptLanguage == ScriptLanguage.groovy) {
      return testCase;
    }

    const generator = GroovyCodeGenerator();
    final source = generator.generate(
      testCase,
      objectRepository: objectRepository,
      defaultPlatform: platform,
    );

    return testCase.copyWith(
      scriptLanguage: ScriptLanguage.groovy,
      scriptSource: source,
    );
  }

  /// Returns true if the test case uses mobile keywords.
  bool _isMobileTestCase(TestCase testCase) {
    if (testCase.steps.any((step) => step.keywordId.startsWith('mobile.'))) {
      return true;
    }
    // For pre-generated Groovy scripts, detect mobile calls from the source.
    final source = testCase.scriptSource;
    if (source != null && source.contains('Mobile.')) {
      return true;
    }
    return false;
  }

  Future<TestRunResult> _runGroovyTestCase(
    TestCase testCase,
    Map<String, TestObject>? objectRepository,
    Map<String, Object?>? variables,
    String? profile,
    String? platform,
    String runId,
    Stopwatch stopwatch,
    DeviceInfo? selectedDevice,
  ) async {
    if (projectPath == null) {
      throw AutomationFailure(
        message:
            'Groovy scripts require a project path to locate the runner JAR.',
        code: 'GROOVY_NO_PROJECT_PATH',
      );
    }

    final javaPath = await GroovyRunnerPaths.findJava();
    if (javaPath == null) {
      throw AutomationFailure(
        message: 'Java runtime not found. Please install JDK 17 or later.',
        code: 'JAVA_NOT_FOUND',
      );
    }

    final runnerJarPath = await GroovyRunnerPaths.findRunnerJar(projectPath!);
    if (runnerJarPath == null) {
      throw AutomationFailure(
        message:
            'Groovy runner JAR not found at tools/groovy-runner/target/groovy-runner-0.1.0.jar. '
            'Please build it with: cd tools/groovy-runner && mvn clean package. '
            'You can also set AUTOMATION_STUDIO_RUNNER_JAR to the absolute JAR path.',
        code: 'GROOVY_RUNNER_JAR_NOT_FOUND',
      );
    }

    final runner = GroovyTestRunner(
      eventBus: eventBus,
      javaPath: javaPath,
      runnerJarPath: runnerJarPath,
      projectPath: projectPath,
      appiumServerUrl: 'http://localhost:$appiumPort',
    );

    // Auto-start Appium for mobile test cases if it is not already running.
    if (_isMobileTestCase(testCase)) {
      eventBus.emit(TestRunLogEvent(
        runId: runId,
        level: RunLogLevel.info,
        message: 'Mobile test case detected; ensuring Appium server is running on port $appiumPort',
      ));
      await AppiumServerManager.start(port: appiumPort);
    }

    final mergedVariables = <String, Object?>{
      ...?variables,
      if (profile != null) 'profile': profile,
      if (selectedDevice == null && platform != null && platform.isNotEmpty)
        'platform': platform,
    };

    return runner.runTestCase(
      testCase,
      profile: profile,
      variables: mergedVariables,
      objectRepository: objectRepository,
      selectedDevice: selectedDevice,
    );
  }

  /// Cancels the current test run.
  ///
  /// Currently a no-op because cancellation requires killing the spawned
  /// Groovy process, which is not yet implemented.
  void cancel() {
    _logger.info('Test run cancellation requested (not yet implemented)');
  }
}
