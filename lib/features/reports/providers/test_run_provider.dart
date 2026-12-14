import 'package:riverpod/riverpod.dart';

import '../../../core/events/event_bus.dart';
import '../../../core/interfaces/test_case.dart';
import '../../../features/object_repository/models/test_object.dart';
import '../../../features/profiles/models/execution_profile.dart';
import '../../../features/devices/models/device_info.dart';
import '../../../features/project_manager/providers/project_provider.dart';
import '../../../features/settings/providers/settings_provider.dart';
import '../../../features/test_suites/models/test_suite.dart';
import '../../../runtime/runner/test_runner.dart';

/// Provider for the global event bus used by the test runner.
final eventBusProvider = Provider<EventBus>((ref) => EventBus());

/// Provider for test run history and execution control.
final testRunHistoryProvider =
    StateNotifierProvider<TestRunHistoryNotifier, List<TestRunResult>>((ref) {
  return TestRunHistoryNotifier(ref);
});

/// Provider for the currently running test count.
final runningTestCountProvider = StateProvider<int>((ref) => 0);

/// Provider for the platform selected for the current run via the toolbar
/// dropdown. When null, the default platform from settings is used.
final selectedRunPlatformProvider = StateProvider<String?>((ref) => null);

class TestRunHistoryNotifier extends StateNotifier<List<TestRunResult>> {
  TestRunHistoryNotifier(this.ref) : super(const []);

  final Ref ref;

  TestRunner get _runner {
    final project = ref.read(currentProjectProvider);
    final settings = ref.read(settingsProvider);
    return TestRunner(
      eventBus: ref.read(eventBusProvider),
      projectPath: project?.path,
      appiumPort: settings.appiumPort,
    );
  }

  /// Runs a single test case and records the result.
  Future<TestRunResult> runTestCase(
    TestCase testCase, {
    String? profile,
    String? platform,
    Map<String, Object?>? variables,
    Map<String, TestObject>? objectRepository,
    DeviceInfo? selectedDevice,
  }) async {
    _incrementRunning();
    try {
      final effectivePlatform = platform ?? selectedDevice?.platform;
      final preparedTestCase = selectedDevice != null
          ? _applyDeviceToTestCase(testCase, selectedDevice)
          : testCase;
      final result = await _runner.runTestCase(
        preparedTestCase,
        profile: profile,
        platform: effectivePlatform,
        variables: variables,
        objectRepository: objectRepository,
      );
      state = [result, ...state];
      return result;
    } finally {
      _decrementRunning();
    }
  }

  /// Injects the selected device into every [mobile.startApplication] step.
  TestCase _applyDeviceToTestCase(TestCase testCase, DeviceInfo device) {
    TestStep patchStep(TestStep step) {
      if (step.keywordId != 'mobile.startApplication') return step;
      final params = Map<String, Object?>.from(step.parameters);
      final capabilities = params['capabilities'] is Map
          ? Map<String, Object?>.from(params['capabilities'] as Map)
          : <String, Object?>{};
      capabilities['deviceName'] = device.name;
      capabilities['udid'] = device.id;
      if (device.version != null) {
        capabilities['platformVersion'] = device.version;
      }
      params['capabilities'] = capabilities;
      // Ensure the platform matches the selected device.
      params['platform'] = device.platform;
      return step.copyWith(parameters: params);
    }

    return testCase.copyWith(
      steps: testCase.steps.map(patchStep).toList(),
    );
  }

  /// Runs every test case referenced by a suite sequentially.
  Future<List<TestRunResult>> runSuite(
    TestSuite suite,
    List<TestCase> availableTestCases, {
    ExecutionProfile? profile,
    String? platform,
    Map<String, TestObject>? objectRepository,
    DeviceInfo? selectedDevice,
  }) async {
    final variables = <String, Object?>{};
    if (profile != null) {
      variables.addAll(profile.variables);
    }

    final effectivePlatform = platform ?? selectedDevice?.platform;

    final results = <TestRunResult>[];
    for (final testCaseId in suite.testCaseIds) {
      final testCase = availableTestCases.cast<TestCase?>().firstWhere(
            (tc) => tc?.id == testCaseId,
            orElse: () => null,
          );
      if (testCase == null) continue;
      final result = await runTestCase(
        testCase,
        profile: profile?.name,
        platform: effectivePlatform,
        variables: variables,
        objectRepository: objectRepository,
        selectedDevice: selectedDevice,
      );
      results.add(result);
    }
    return results;
  }

  void clear() => state = [];

  void _incrementRunning() {
    ref.read(runningTestCountProvider.notifier).state++;
  }

  void _decrementRunning() {
    final notifier = ref.read(runningTestCountProvider.notifier);
    notifier.state = (notifier.state - 1).clamp(0, notifier.state);
  }
}
