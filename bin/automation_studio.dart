import 'dart:convert';
import 'dart:io';

import 'package:automation_studio/core/events/event_bus.dart';
import 'package:automation_studio/core/interfaces/test_case.dart';
import 'package:automation_studio/core/storage/local_storage.dart';
import 'package:automation_studio/features/environment_doctor/models/diagnostic_item.dart';
import 'package:automation_studio/features/environment_doctor/services/environment_doctor_cli_service.dart';
import 'package:automation_studio/features/object_repository/models/test_object.dart';
import 'package:automation_studio/features/project_manager/services/groovy_export_service.dart';
import 'package:automation_studio/features/project_manager/services/project_build_service.dart';
import 'package:automation_studio/runtime/keywords/keyword_registry.dart';
import 'package:automation_studio/runtime/runner/test_runner.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    _printUsage();
    exit(1);
  }

  final command = args.first;
  final remaining = args.sublist(1);

  switch (command) {
    case 'doctor':
      await _runDoctor();
    case 'run':
      await _runProject(remaining);
    case 'export':
      await _exportProject(remaining);
    case 'build':
      await _buildProject(remaining);
    default:
      print('Unknown command: $command');
      _printUsage();
      exit(1);
  }
}

void _printUsage() {
  print('''
Automation Studio CLI

Usage:
  dart bin/doctor.dart                             Run environment diagnostics
  automation_studio run --project <path>           Run a test project
  automation_studio export --project <path>        Export test cases to .groovy scripts
  automation_studio build --project <path>         Build a distributable package
                        [--output <dir>] [--profile <name>] [--zip]

Note: doctor is provided as a standalone Dart script so it can run without
a Flutter engine. The other commands require a Flutter-built executable.
''');
}

Future<void> _runDoctor() async {
  final report = await const EnvironmentDoctorCliService().diagnose();
  for (final item in report.items) {
    final isReady = item.status == DiagnosticStatus.ready;
    final status = isReady ? '✓' : '✗';
    print('$status ${item.name}: ${item.status.name}');
    if (item.message != null) {
      print('  ${item.message}');
    }
    if (item.version != null) {
      print('  Version/Path: ${item.version}');
    }
    if (item.remediation != null) {
      print('  → ${item.remediation}');
    }
  }
  exit(report.isReady ? 0 : 2);
}

Future<void> _runProject(List<String> args) async {
  String? projectPath;
  String? testCaseId;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--project' && i + 1 < args.length) {
      projectPath = args[++i];
    } else if (arg == '--test-case' && i + 1 < args.length) {
      testCaseId = args[++i];
    }
  }

  if (projectPath == null) {
    print('Error: --project is required');
    exit(1);
  }

  KeywordRegistry.initialize();
  final eventBus = EventBus();
  final runner = TestRunner(eventBus: eventBus);

  final projectData = await LocalStorage.readJson('$projectPath/project.json');
  print('Running project: ${projectData['name']}');
  final objects = await _loadObjectRepository(projectPath);

  if (testCaseId != null) {
    final testCase = await _findTestCase(projectPath, testCaseId);
    if (testCase == null) {
      print('Error: test case "$testCaseId" not found');
      exit(1);
    }
    final result = await runner.runTestCase(
      testCase,
      objectRepository: objects,
    );
    print('Result: ${result.success ? 'PASS' : 'FAIL'}');
    exit(result.success ? 0 : 1);
  } else {
    print('Running all test cases is not implemented yet in CLI.');
    exit(0);
  }
}

Future<Map<String, TestObject>> _loadObjectRepository(String projectPath) async {
  final dir = Directory('$projectPath/ObjectRepository');
  if (!await dir.exists()) return {};

  final objects = <String, TestObject>{};
  await for (final entity in dir.list(recursive: true)) {
    if (entity is File && entity.path.endsWith('.json')) {
      try {
        final content = await entity.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        final object = TestObject.fromJson(json);
        objects[object.id] = object;
      } on Exception {
        // Ignore malformed object files.
      }
    }
  }
  return objects;
}

Future<TestCase?> _findTestCase(String projectPath, String testCaseId) async {
  final dir = Directory('$projectPath/TestCases');
  if (!await dir.exists()) return null;

  TestCase? match;
  await for (final entity in dir.list(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.json')) continue;
    try {
      final content = await entity.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      final testCase = TestCase.fromJson(json);
      if (testCase.id == testCaseId) {
        match = testCase;
        break;
      }
    } on Exception {
      // Ignore malformed test case files.
    }
  }
  return match;
}

Future<void> _exportProject(List<String> args) async {
  String? projectPath;
  String? outputDir;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--project' && i + 1 < args.length) {
      projectPath = args[++i];
    } else if (arg == '--output' && i + 1 < args.length) {
      outputDir = args[++i];
    }
  }

  if (projectPath == null) {
    print('Error: --project is required');
    exit(1);
  }

  outputDir ??= '$projectPath/Scripts';
  final objects = await _loadObjectRepository(projectPath);
  final exported = await GroovyExportService.exportTestCases(
    '$projectPath/TestCases',
    outputDir,
    objectRepository: objects,
  );

  print('Exported ${exported.length} test case(s) to $outputDir');
  for (final file in exported) {
    print('  - ${file.path}');
  }
  exit(0);
}

Future<void> _buildProject(List<String> args) async {
  String? projectPath;
  String? outputDir;
  String? runnerJarPath;
  final profiles = <String>[];
  var zip = false;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--project' && i + 1 < args.length) {
      projectPath = args[++i];
    } else if (arg == '--output' && i + 1 < args.length) {
      outputDir = args[++i];
    } else if (arg == '--runner-jar' && i + 1 < args.length) {
      runnerJarPath = args[++i];
    } else if (arg == '--profile' && i + 1 < args.length) {
      profiles.add(args[++i]);
    } else if (arg == '--zip') {
      zip = true;
    }
  }

  if (projectPath == null) {
    print('Error: --project is required');
    exit(1);
  }

  outputDir ??= '$projectPath/dist';

  try {
    final dist = await ProjectBuildService.build(
      projectPath: projectPath,
      outputDir: outputDir,
      runnerJarPath: runnerJarPath,
      profiles: profiles.isEmpty ? null : profiles,
      zip: zip,
    );
    print('Built project package: ${dist.path}');
    if (zip) {
      print('Archive: $outputDir.zip');
    }
    print('Run with:');
    print('  ./${dist.path}/run.sh Scripts/<folder>/<test-case>.groovy [profile]');
    print('  ./${dist.path}/run.sh Scripts/Suites/<suite>.groovy [profile]');
    exit(0);
  } on Exception catch (e) {
    print('Build failed: $e');
    exit(1);
  }
}
