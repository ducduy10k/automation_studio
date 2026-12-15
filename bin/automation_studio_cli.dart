import 'dart:convert';
import 'dart:io';

import 'package:automation_studio/core/events/event_bus.dart';
import 'package:automation_studio/features/devices/models/device_info.dart';
import 'package:automation_studio/features/devices/services/device_discovery_service.dart';
import 'package:automation_studio/core/interfaces/test_case.dart';
import 'package:automation_studio/features/object_repository/models/test_object.dart';
import 'package:automation_studio/runtime/runner/test_runner.dart';
import 'package:path/path.dart' as p;

/// Standalone headless CLI for Automation Studio.
///
/// This CLI does NOT import Flutter, so it can be compiled with
/// `dart compile exe` and distributed as a native binary alongside the
/// Flutter desktop app.
///
/// Usage:
///   automation_studio_cli run <path-to-test-case.json|.groovy> [--profile <name>]
///
/// Example:
///   automation_studio_cli run \
///     project_demo/automation_demo/TestCases/token_utils_demo/token_utils_demo.json \
///     --profile default
Future<void> main(List<String> args) async {
  if (args.isEmpty || (args[0] != 'run' && args[0] != '--help' && args[0] != '-h' && args[0] != '--version')) {
    _printUsage();
    exit(1);
  }

  if (args[0] == '--help' || args[0] == '-h') {
    _printUsage();
    exit(0);
  }

  if (args[0] == '--version') {
    print('Automation Studio CLI (headless)');
    exit(0);
  }

  String? testCasePath;
  String? profile;
  String? deviceId;
  var appiumPort = 4723;
  for (var i = 1; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--device' && i + 1 < args.length) {
      deviceId = args[++i];
    } else if (arg == '--profile' && i + 1 < args.length) {
      profile = args[++i];
    } else if (arg == '--appium-port' && i + 1 < args.length) {
      appiumPort = int.tryParse(args[++i]) ?? 4723;
    } else if (!arg.startsWith('--') && testCasePath == null) {
      testCasePath = arg;
    }
  }

  if (testCasePath == null) {
    print('Error: test case JSON path is required.');
    _printUsage();
    exit(1);
  }

  final testCaseFile = File(testCasePath);
  if (!await testCaseFile.exists()) {
    print('Error: test case not found: $testCasePath');
    exit(1);
  }

  final projectPath = _findProjectRoot(testCasePath);
  if (projectPath == null) {
    print('Error: could not locate project.json for $testCasePath');
    print('Make sure the test case is inside a valid Automation Studio project.');
    exit(1);
  }

  final eventBus = EventBus();
  _subscribeToEvents(eventBus);

  final projectData = jsonDecode(
    await File(p.join(projectPath, 'project.json')).readAsString(),
  ) as Map<String, dynamic>;
  print('Project: ${projectData['name'] ?? p.basename(projectPath)}');
  print('Profile: ${profile ?? 'default'}');
  print('');

  final TestCase testCase;
  if (testCasePath.toLowerCase().endsWith('.groovy')) {
    testCase = TestCase(
      id: p.basenameWithoutExtension(testCasePath),
      name: p.basenameWithoutExtension(testCasePath),
      scriptLanguage: ScriptLanguage.groovy,
      scriptSource: await testCaseFile.readAsString(),
    );
  } else {
    final testCaseJson = jsonDecode(await testCaseFile.readAsString())
        as Map<String, dynamic>;
    testCase = TestCase.fromJson(testCaseJson);
  }

  final objects = await _loadObjectRepository(projectPath);
  final variables = await _loadProfileVariables(projectPath, profile);

  DeviceInfo? selectedDevice;
  if (deviceId != null) {
    for (final platform in ['Android', 'iOS']) {
      final devices = await DeviceDiscoveryService.discoverDevices(platform);
      for (final device in devices) {
        if (device.id == deviceId) selectedDevice = device;
      }
      if (selectedDevice != null) break;
    }
    if (selectedDevice == null) {
      print('Error: connected device "$deviceId" not found.');
      exit(1);
    }
    print('Device: ${selectedDevice.name} (${selectedDevice.id}, ${selectedDevice.platform})');
  }

  final runner = TestRunner(
    eventBus: eventBus,
    projectPath: projectPath,
    appiumPort: appiumPort,
  );

  final result = await runner.runTestCase(
    testCase,
    profile: profile,
    variables: variables,
    objectRepository: objects,
    selectedDevice: selectedDevice,
  );

  print('');
  print('Result: ${result.success ? 'PASS' : 'FAIL'}'
      '${result.error != null ? ' - ${result.error!.message}' : ''}');
  exit(result.success ? 0 : 1);
}

void _printUsage() {
  print('''
Automation Studio CLI (headless)

Usage:
  automation_studio_cli run <path-to-test-case.json|.groovy> [--profile <name>] [--appium-port <port>] [--device <serial-or-udid>]

Examples:
  automation_studio_cli run project/TestCases/demo/demo.json
  automation_studio_cli run project/TestCases/demo/demo.json --profile default
  automation_studio_cli run project/Scripts/token_utils.groovy --profile default
  automation_studio_cli run project/TestCases/mobile/login.json --appium-port 4724

Environment variables:
  AUTOMATION_STUDIO_RUNNER_JAR  Absolute path to the Groovy runner JAR.
                                Defaults to locating it relative to this binary
                                or inside the project tree.
''');
}

void _subscribeToEvents(EventBus eventBus) {
  eventBus.on<TestRunLogEvent>().listen((event) {
    final prefix = switch (event.level) {
      RunLogLevel.info => '[INFO]',
      RunLogLevel.success => '[OK]',
      RunLogLevel.warning => '[WARN]',
      RunLogLevel.error => '[ERROR]',
    };
    print('$prefix ${event.message}');
  });

  eventBus.on<StepRunStartedEvent>().listen((event) {
    print('→ ${event.keywordId}');
  });

  eventBus.on<StepRunFinishedEvent>().listen((event) {
    if (event.success) {
      print('  ✓ ${event.keywordId}');
    } else {
      print('  ✗ ${event.keywordId}${event.error != null ? ': ${event.error}' : ''}');
    }
  });
}

/// Walks up from [testCasePath] until it finds a directory containing
/// project.json. Returns that directory path, or null if not found.
String? _findProjectRoot(String testCasePath) {
  var dir = Directory(p.absolute(p.dirname(testCasePath)));
  final seen = <String>{};
  while (true) {
    final current = dir.path;
    if (seen.contains(current)) return null;
    seen.add(current);

    final projectFile = File(p.join(current, 'project.json'));
    if (projectFile.existsSync()) return current;

    final parent = dir.parent;
    if (parent.path == current) return null;
    dir = parent;
  }
}

Future<Map<String, TestObject>> _loadObjectRepository(String projectPath) async {
  final dir = Directory(p.join(projectPath, 'ObjectRepository'));
  if (!await dir.exists()) return {};

  final objects = <String, TestObject>{};
  await for (final entity in dir.list(recursive: true)) {
    if (entity is File && entity.path.endsWith('.json')) {
      try {
        final content = await entity.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        final object = TestObject.fromJson(json);
        objects[object.id] = object;
      } on Exception catch (e) {
        print('[WARN] Failed to load object ${entity.path}: $e');
      }
    }
  }
  return objects;
}

Future<Map<String, Object?>> _loadProfileVariables(
  String projectPath,
  String? profile,
) async {
  final name = profile ?? 'default';
  final file = File(p.join(projectPath, 'Profiles', '$name.json'));
  if (!await file.exists()) {
    if (profile != null) {
      print('[WARN] Profile "$profile" not found, using empty variables.');
    }
    return {};
  }

  try {
    final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final variables = json['variables'];
    if (variables is Map<String, dynamic>) {
      return variables.cast<String, Object?>();
    }
    return {};
  } on Exception catch (e) {
    print('[WARN] Failed to load profile "$name": $e');
    return {};
  }
}
