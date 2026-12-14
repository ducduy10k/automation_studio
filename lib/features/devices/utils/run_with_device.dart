import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/interfaces/test_case.dart';
import '../../../features/object_repository/models/test_object.dart';
import '../../../features/profiles/models/execution_profile.dart';
import '../../../features/reports/providers/test_run_provider.dart';
import '../../../features/test_suites/models/test_suite.dart';
import '../../../runtime/runner/test_runner.dart';
import '../dialogs/device_picker_dialog.dart';
import '../models/device_info.dart';

/// Runs a test case, showing a device picker first when the target platform
/// is mobile.
///
/// Returns the [TestRunResult], or null if the user cancelled the device
/// picker.
Future<TestRunResult?> runTestCaseWithDevicePicker(
  BuildContext context,
  WidgetRef ref, {
  required TestCase testCase,
  String? profile,
  required String platform,
  Map<String, Object?>? variables,
  Map<String, TestObject>? objectRepository,
}) async {
  final isMobile = platform.toLowerCase() == 'android' ||
      platform.toLowerCase() == 'ios';

  DeviceInfo? selectedDevice;
  if (isMobile) {
    selectedDevice = await showDevicePicker(context, platform: platform);
    if (selectedDevice == null) return null;
  }

  if (!context.mounted) return null;

  return ref.read(testRunHistoryProvider.notifier).runTestCase(
        testCase,
        profile: profile,
        platform: platform,
        variables: variables,
        objectRepository: objectRepository,
        selectedDevice: selectedDevice,
      );
}

/// Runs a test suite, showing a device picker first when the target platform
/// is mobile.
///
/// Returns the list of [TestRunResult]s, or null if the user cancelled the
/// device picker.
Future<List<TestRunResult>?> runSuiteWithDevicePicker(
  BuildContext context,
  WidgetRef ref, {
  required TestSuite suite,
  required List<TestCase> availableTestCases,
  ExecutionProfile? profile,
  required String platform,
  Map<String, TestObject>? objectRepository,
}) async {
  final isMobile = platform.toLowerCase() == 'android' ||
      platform.toLowerCase() == 'ios';

  DeviceInfo? selectedDevice;
  if (isMobile) {
    selectedDevice = await showDevicePicker(context, platform: platform);
    if (selectedDevice == null) return null;
  }

  if (!context.mounted) return null;

  return ref.read(testRunHistoryProvider.notifier).runSuite(
        suite,
        availableTestCases,
        profile: profile,
        platform: platform,
        objectRepository: objectRepository,
        selectedDevice: selectedDevice,
      );
}
