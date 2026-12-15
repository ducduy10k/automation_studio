import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../core/errors/failure.dart';
import '../../features/devices/models/device_info.dart';
import '../../core/events/event_bus.dart';
import '../../core/interfaces/test_case.dart';
import '../../features/object_repository/models/test_object.dart';
import 'test_runner.dart';

/// Locates the Java executable and the Groovy runner JAR.
class GroovyRunnerPaths {
  GroovyRunnerPaths._();

  /// Returns the path to the `java` executable, or `null` if not found.
  static Future<String?> findJava() async {
    // First, try invoking `java` from PATH, but reject the macOS stub that
    // prints "Unable to locate a Java Runtime".
    try {
      final result = await Process.run('java', ['-version']);
      final combined = '${result.stdout}\n${result.stderr}';
      if (result.exitCode == 0 &&
          !combined.contains('Unable to locate a Java Runtime')) {
        return 'java';
      }
    } on Exception {
      // Fall through to known paths.
    }

    final candidates = <String>[];
    final home = Platform.environment['HOME'];
    if (Platform.isMacOS) {
      candidates.addAll([
        '/Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/temurin-21.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/zulu-17.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/zulu-21.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/jdk-17.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/jdk-21.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/jdk1.8.0_202.jdk/Contents/Home/bin/java',
        '/opt/homebrew/opt/openjdk/bin/java',
        '/opt/homebrew/opt/openjdk@17/bin/java',
        '/opt/homebrew/opt/openjdk@21/bin/java',
        '/usr/local/opt/openjdk/bin/java',
        '/usr/local/opt/openjdk@17/bin/java',
        '/usr/local/opt/openjdk@21/bin/java',
        if (home != null)
          '$home/.sdkman/candidates/java/current/bin/java',
      ]);
    } else if (Platform.isWindows) {
      candidates
        ..add(r'C:\Program Files\Java\jdk-17\bin\java.exe')
        ..add(
            r'C:\Program Files\Eclipse Adoptium\jdk-17.0.0.35-hotspot\bin\java.exe');
      final javaHome = Platform.environment['JAVA_HOME'];
      if (javaHome != null) {
        candidates.add(p.join(javaHome, 'bin', 'java.exe'));
      }
    } else if (Platform.isLinux) {
      candidates
        ..add('/usr/bin/java')
        ..add('/usr/lib/jvm/java-17/bin/java')
        ..add('/usr/lib/jvm/default-java/bin/java');
    }

    for (final candidate in candidates) {
      if (await File(candidate).exists()) {
        return candidate;
      }
    }
    return null;
  }

  /// Returns the path to the built Groovy runner JAR, or `null` if not found.
  ///
  /// Searches, in order:
  /// 1. The `AUTOMATION_STUDIO_RUNNER_JAR` environment variable.
  /// 2. Inside [projectPath] at `tools/groovy-runner/target/groovy-runner-0.1.0.jar`
  ///    (allows projects to bundle their own runner).
  /// 3. Walking up from [projectPath] looking for the Automation Studio repo root.
  /// 4. Walking up from the current working directory and executable directory
  ///    looking for the repo root (including locally built desktop apps).
  /// 5. A few common fallback locations.
  static Future<String?> findRunnerJar(String projectPath) async {
    const jarName = 'groovy-runner-0.1.0.jar';
    const jarSubPath = 'tools/groovy-runner/target';

    final envPath = Platform.environment['AUTOMATION_STUDIO_RUNNER_JAR'];
    if (envPath != null && await File(envPath).exists()) {
      return envPath;
    }

    // When distributed as an installed bundle, the runner JAR lives next to
    // the running executable (e.g. inside a macOS .app bundle).
    try {
      final exeDir = p.dirname(Platform.resolvedExecutable);
      final installedCandidates = [
        p.join(exeDir, '..', 'Resources', 'tools', jarName),
        p.join(exeDir, '..', 'tools', jarName),
        p.join(exeDir, 'tools', jarName),
      ];
      for (final candidate in installedCandidates) {
        if (await File(candidate).exists()) return candidate;
      }
    } on Exception {
      // Ignore; fallback to path-based discovery.
    }

    final searchRoots = <String>{
      projectPath,
      Directory.current.path,
      p.dirname(Platform.resolvedExecutable),
    };

    for (final root in searchRoots) {
      final candidate = p.join(root, jarSubPath, jarName);
      if (await File(candidate).exists()) return candidate;
    }

    for (final root in searchRoots) {
      var dir = Directory(root);
      final seen = <String>{};
      while (true) {
        final current = dir.path;
        if (seen.contains(current)) break;
        seen.add(current);
        final candidate = p.join(current, jarSubPath, jarName);
        if (await File(candidate).exists()) return candidate;
        final parent = dir.parent;
        if (parent.path == current) break;
        dir = parent;
      }
    }

    final fallbackPaths = <String>[
      p.join(Directory.current.path, '..', jarSubPath, jarName),
      p.join(Directory.current.path, '..', '..', jarSubPath, jarName),
      '/opt/automation-studio/$jarSubPath/$jarName',
    ];
    for (final candidate in fallbackPaths) {
      if (await File(candidate).exists()) return candidate;
    }

    return null;
  }
}

/// Executes a test case whose source is a Groovy script.
///
/// The runner spawns the Java/Groovy process, feeds it the script, object
/// repository and variables as temporary files, and parses the JSON events
/// printed to stdout.
class GroovyTestRunner {
  GroovyTestRunner({
    required this.eventBus,
    required this.javaPath,
    required this.runnerJarPath,
    this.projectPath,
    this.appiumServerUrl,
  });

  final EventBus eventBus;
  final String javaPath;
  final String runnerJarPath;
  final String? projectPath;
  final String? appiumServerUrl;

  Future<TestRunResult> runTestCase(
    TestCase testCase, {
    String? profile,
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
      message: 'Starting Groovy test run for "${testCase.name}"',
    ));

    final tempDir = await Directory.systemTemp.createTemp('as_groovy_');
    Process? process;

    try {
      final scriptFile = await _writeScript(tempDir, testCase);
      final objectsFile = await _writeObjects(tempDir, objectRepository ?? {});
      final variablesFile = await _writeVariables(tempDir, variables ?? {});

      File? deviceFile;
      if (selectedDevice != null) {
        deviceFile = File(p.join(tempDir.path, 'device.json'));
        await deviceFile.writeAsString(jsonEncode(selectedDevice.toSessionJson()));
      }

      final libJars = await _findProjectLibJars();
      final separator = Platform.isWindows ? ';' : ':';
      final classpath = [runnerJarPath, ...libJars].join(separator);

      final arguments = <String>[
        if (appiumServerUrl != null) '-Dappium.serverUrl=$appiumServerUrl',
        '-cp',
        classpath,
        'com.automationstudio.groovy.GroovyRunner',
        '--script',
        scriptFile.path,
        '--objects',
        objectsFile.path,
        '--variables',
        variablesFile.path,
        if (deviceFile != null) ...['--device', deviceFile.path],
      ];

      eventBus.emit(TestRunLogEvent(
        runId: runId,
        level: RunLogLevel.info,
        message: 'Spawning: $javaPath ${arguments.join(' ')}',
      ));
      eventBus.emit(TestRunLogEvent(
        runId: runId,
        level: RunLogLevel.info,
        message: 'Temp dir: ${tempDir.path}',
      ));

      process = await Process.start(
        javaPath,
        arguments,
        workingDirectory: tempDir.path,
      );

      // Forward any stderr lines as error logs so Java stack traces are visible.
      process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) return;
        eventBus.emit(TestRunLogEvent(
          runId: runId,
          level: RunLogLevel.error,
          message: '[runner stderr] $trimmed',
        ));
      });

      final stepResults = <StepRunResult>[];
      String? lastKeywordId;

      await for (final line in process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;

        try {
          final json = jsonDecode(trimmed) as Map<String, dynamic>;
          final type = json['type'] as String?;

          switch (type) {
            case 'log':
              _emitLog(runId, json);
            case 'stepStarted':
              final keywordId = json['keywordId'] as String?;
              lastKeywordId = keywordId;
              if (keywordId != null) {
                eventBus.emit(StepRunStartedEvent(
                  runId: runId,
                  stepId: keywordId,
                  keywordId: keywordId,
                ));
              }
            case 'stepFinished':
              final keywordId =
                  json['keywordId'] as String? ?? lastKeywordId ?? 'unknown';
              final success = json['success'] as bool? ?? false;
              final durationMs = json['durationMs'] as int?;
              final output = json['output'] as String?;
              final error = json['error'] as String?;
              final stepResult = StepRunResult(
                stepId: keywordId,
                keywordId: keywordId,
                success: success,
                duration: durationMs != null
                    ? Duration(milliseconds: durationMs)
                    : null,
                error: error != null ? AutomationFailure(message: error) : null,
                output: output,
              );
              stepResults.add(stepResult);
              eventBus.emit(StepRunFinishedEvent(
                runId: runId,
                stepId: keywordId,
                keywordId: keywordId,
                success: success,
                error: error,
              ));
            case 'result':
              final success = json['success'] as bool? ?? false;
              final error = json['error'] as String?;
              stopwatch.stop();
              eventBus
                  .emit(TestRunFinishedEvent(runId: runId, success: success));
              eventBus.emit(TestRunLogEvent(
                runId: runId,
                level: success ? RunLogLevel.success : RunLogLevel.error,
                message: success
                    ? 'Groovy test run finished successfully in ${stopwatch.elapsed.inMilliseconds}ms'
                    : 'Groovy test run failed: ${error ?? 'unknown error'}',
              ));
              return TestRunResult(
                runId: runId,
                testCaseId: testCase.id,
                success: success,
                stepResults: stepResults,
                duration: stopwatch.elapsed,
                error: error != null ? AutomationFailure(message: error) : null,
              );
          }
        } on FormatException catch (e) {
          eventBus.emit(TestRunLogEvent(
            runId: runId,
            level: RunLogLevel.warning,
            message: 'Ignoring non-JSON output from runner: $trimmed ($e)',
          ));
        }
      }

      // If the process exits without a 'result' line, derive the result from
      // the exit code and collected step results.
      final exitCode = await process.exitCode;
      stopwatch.stop();
      final success = exitCode == 0 && stepResults.every((r) => r.success);

      eventBus.emit(TestRunFinishedEvent(runId: runId, success: success));
      eventBus.emit(TestRunLogEvent(
        runId: runId,
        level: success ? RunLogLevel.success : RunLogLevel.error,
        message: success
            ? 'Groovy test run finished in ${stopwatch.elapsed.inMilliseconds}ms'
            : 'Groovy test run failed (exit code $exitCode)',
      ));

      return TestRunResult(
        runId: runId,
        testCaseId: testCase.id,
        success: success,
        stepResults: stepResults,
        duration: stopwatch.elapsed,
      );
    } on Failure catch (e) {
      stopwatch.stop();
      process?.kill();
      eventBus.emit(TestRunFinishedEvent(runId: runId, success: false));
      eventBus.emit(TestRunLogEvent(
        runId: runId,
        level: RunLogLevel.error,
        message: 'Groovy test run failed: ${e.message}',
      ));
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
      process?.kill();
      eventBus.emit(TestRunFinishedEvent(runId: runId, success: false));
      eventBus.emit(TestRunLogEvent(
        runId: runId,
        level: RunLogLevel.error,
        message: 'Groovy test run failed: $e',
      ));
      return TestRunResult(
        runId: runId,
        testCaseId: testCase.id,
        success: false,
        stepResults: const [],
        duration: stopwatch.elapsed,
        error: InternalFailure(message: e.toString()),
      );
    } finally {
      await _safeDelete(tempDir);
    }
  }

  Future<File> _writeScript(Directory tempDir, TestCase testCase) async {
    final file = File(p.join(tempDir.path, 'test.groovy'));
    final source = testCase.scriptSource ?? '';
    final imports = testCase.imports;
    final buffer = StringBuffer();
    if (imports.isNotEmpty) {
      buffer
        ..writeln(imports.join('\n'))
        ..writeln();
    }
    buffer.write(source);
    await file.writeAsString(buffer.toString());
    return file;
  }

  Future<File> _writeObjects(
    Directory tempDir,
    Map<String, TestObject> objectRepository,
  ) async {
    final file = File(p.join(tempDir.path, 'objects.json'));
    final json = <String, dynamic>{
      for (final entry in objectRepository.entries)
        entry.key: entry.value.toJson(),
    };
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(json));
    return file;
  }

  Future<File> _writeVariables(
    Directory tempDir,
    Map<String, Object?> variables,
  ) async {
    final file = File(p.join(tempDir.path, 'variables.json'));
    await file
        .writeAsString(const JsonEncoder.withIndent('  ').convert(variables));
    return file;
  }

  void _emitLog(String runId, Map<String, dynamic> json) {
    final levelName = json['level'] as String? ?? 'info';
    final message = json['message'] as String? ?? '';
    final level = RunLogLevel.values.byName(levelName);
    eventBus.emit(TestRunLogEvent(
      runId: runId,
      level: level,
      message: message,
    ));
  }

  /// Returns any extra JAR files placed in `<project>/libs` so users can drop
  /// custom libraries (e.g. dcrb-token-utils.jar) into their project.
  Future<List<String>> _findProjectLibJars() async {
    final path = projectPath;
    if (path == null || path.isEmpty) return const [];

    final libsDir = Directory(p.join(path, 'libs'));
    if (!await libsDir.exists()) return const [];

    final jars = <String>[];
    await for (final entity in libsDir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.jar')) {
        jars.add(entity.path);
      }
    }
    return jars;
  }

  Future<void> _safeDelete(Directory dir) async {
    try {
      await dir.delete(recursive: true);
    } on Exception {
      // Best-effort cleanup.
    }
  }
}
