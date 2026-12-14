import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart' as logging;
import 'package:path/path.dart' as p;

import '../../../core/storage/local_storage.dart';
import '../../../features/object_repository/models/test_object.dart';
import 'groovy_export_service.dart';

/// Builds an Automation Studio project into a self-contained distributable
/// package that can run without the Flutter UI.
///
/// The output package contains:
/// - Exported `.groovy` scripts
/// - Object repository assets
/// - Selected execution profiles
/// - Java runner fat JAR
/// - Platform launcher scripts (`run.sh`, `run.bat`)
/// - `build.json` metadata
class ProjectBuildService {
  ProjectBuildService._();

  static final _logger = logging.Logger('ProjectBuildService');

  /// Builds [projectPath] into [outputDir].
  ///
  /// [runnerJarPath] defaults to the IDE-bundled runner JAR.
  /// [profiles] selects which profile names to include (defaults to all).
  /// When [zip] is true, the output directory is archived to [outputDir].zip.
  static Future<Directory> build({
    required String projectPath,
    required String outputDir,
    String? runnerJarPath,
    List<String>? profiles,
    bool zip = false,
  }) async {
    final projectDir = Directory(projectPath);
    final targetDir = Directory(outputDir);
    if (!await projectDir.exists()) {
      throw ArgumentError('Project not found: $projectPath');
    }
    await targetDir.create(recursive: true);

    final resolvedRunnerJar = await _resolveRunnerJar(runnerJarPath);
    final projectName = await _readProjectName(projectPath);
    final selectedProfiles = profiles ?? await _listProfiles(projectPath);

    _logger.info('Building project "$projectName" -> ${targetDir.path}');

    // Export test cases and suites to Groovy scripts.
    final testCasesDir = p.join(projectPath, 'TestCases');
    final testSuitesDir = p.join(projectPath, 'TestSuites');
    final scriptsDir = p.join(targetDir.path, 'Scripts');
    final objects = await _loadObjectRepository(projectPath);
    await GroovyExportService.exportTestCases(
      testCasesDir,
      scriptsDir,
      objectRepository: objects,
    );
    await GroovyExportService.exportTestSuites(
      testSuitesDir,
      scriptsDir,
      testCasesDir,
      objectRepository: objects,
    );

    // Copy object repository.
    final objectsSource = Directory(p.join(projectPath, 'ObjectRepository'));
    final objectsTarget = Directory(p.join(targetDir.path, 'ObjectRepository'));
    if (await objectsSource.exists()) {
      await _copyDirectory(objectsSource, objectsTarget);
    }

    // Copy selected profiles.
    final profilesSource = Directory(p.join(projectPath, 'Profiles'));
    final profilesTarget = Directory(p.join(targetDir.path, 'Profiles'));
    if (await profilesSource.exists()) {
      await _copyProfiles(profilesSource, profilesTarget, selectedProfiles);
    }

    // Copy runner JAR.
    final runnerTarget = File(p.join(targetDir.path, p.basename(resolvedRunnerJar)));
    await File(resolvedRunnerJar).copy(runnerTarget.path);

    // Write launcher scripts.
    await _writeShellLauncher(targetDir.path);
    await _writeBatchLauncher(targetDir.path);

    // Write build metadata.
    await _writeBuildMetadata(
      targetDir.path,
      projectName: projectName,
      profiles: selectedProfiles,
      runnerJarName: p.basename(resolvedRunnerJar),
    );

    // Optionally archive the package.
    if (zip) {
      final archivePath = '$outputDir.zip';
      await _zipDirectory(targetDir.path, archivePath);
      _logger.info('Archive created: $archivePath');
    }

    _logger.info('Build complete: ${targetDir.path}');
    return targetDir;
  }

  static Future<String> _resolveRunnerJar(String? runnerJarPath) async {
    if (runnerJarPath != null) {
      if (!await File(runnerJarPath).exists()) {
        throw ArgumentError('Runner JAR not found: $runnerJarPath');
      }
      return runnerJarPath;
    }

    // Default to the runner JAR built from the IDE source tree.
    final roots = _candidateIdeRoots();
    for (final root in roots) {
      final candidate = p.join(
        root,
        'tools',
        'groovy-runner',
        'target',
        'groovy-runner-0.1.0.jar',
      );
      if (await File(candidate).exists()) {
        return candidate;
      }
    }
    throw StateError(
      'Runner JAR not found. Build it first: cd tools/groovy-runner && mvn clean package',
    );
  }

  static List<String> _candidateIdeRoots() {
    final roots = <String>[];
    try {
      final script = Platform.script.toFilePath();
      final scriptDir = p.dirname(script);
      // bin/automation_studio.dart -> project root
      roots.add(p.normalize(p.join(scriptDir, '..')));
    } on Exception {
      // Ignore; fallback to cwd.
    }
    roots.add(Directory.current.path);
    roots.add(p.normalize(p.join(Directory.current.path, '..')));
    roots.add(p.normalize(p.join(Directory.current.path, '..', '..')));
    return roots;
  }

  static Future<String> _readProjectName(String projectPath) async {
    try {
      final json = await LocalStorage.readJson(p.join(projectPath, 'project.json'));
      return (json['name'] as String?) ?? 'Untitled';
    } on Exception {
      return 'Untitled';
    }
  }

  static Future<List<String>> _listProfiles(String projectPath) async {
    final dir = Directory(p.join(projectPath, 'Profiles'));
    if (!await dir.exists()) return const ['default'];
    final names = <String>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        names.add(p.basenameWithoutExtension(entity.path));
      }
    }
    return names.isEmpty ? const ['default'] : names;
  }

  static Future<Map<String, TestObject>> _loadObjectRepository(String projectPath) async {
    final dir = Directory(p.join(projectPath, 'ObjectRepository'));
    final objects = <String, TestObject>{};
    if (!await dir.exists()) return objects;
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          final json = jsonDecode(content) as Map<String, dynamic>;
          final object = TestObject.fromJson(json);
          objects[object.id] = object;
        } on Exception catch (e) {
          _logger.warning('Failed to load object ${entity.path}: $e');
        }
      }
    }
    return objects;
  }

  static Future<void> _copyDirectory(Directory source, Directory target) async {
    await target.create(recursive: true);
    await for (final entity in source.list(recursive: true)) {
      if (entity is File) {
        final relative = p.relative(entity.path, from: source.path);
        final dest = File(p.join(target.path, relative));
        await dest.create(recursive: true);
        await entity.copy(dest.path);
      }
    }
  }

  static Future<void> _copyProfiles(
    Directory source,
    Directory target,
    List<String> profiles,
  ) async {
    await target.create(recursive: true);
    await for (final entity in source.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        final name = p.basenameWithoutExtension(entity.path);
        if (profiles.contains(name)) {
          await entity.copy(p.join(target.path, p.basename(entity.path)));
        }
      }
    }
  }

  static Future<void> _writeShellLauncher(String outputDir) async {
    final file = File(p.join(outputDir, 'run.sh'));
    await file.writeAsString(r'''
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNNER_JAR="$SCRIPT_DIR/groovy-runner-0.1.0.jar"

if [[ ! -f "$RUNNER_JAR" ]]; then
    echo "Runner JAR not found: $RUNNER_JAR"
    exit 1
fi

SCRIPT="${1:-}"
PROFILE="${2:-default}"

if [[ -z "$SCRIPT" ]]; then
    echo "Usage: ./run.sh <path-to-groovy-script> [profile]"
    exit 1
fi

# Resolve script path relative to this launcher if not absolute.
if [[ "$SCRIPT" != /* ]]; then
    SCRIPT="$SCRIPT_DIR/$SCRIPT"
fi

exec java -jar "$RUNNER_JAR" \
  --script "$SCRIPT" \
  --objects "$SCRIPT_DIR/ObjectRepository" \
  --variables "$SCRIPT_DIR/Profiles/$PROFILE.json"
''');
    await _makeExecutable(file);
  }

  static Future<void> _writeBatchLauncher(String outputDir) async {
    final file = File(p.join(outputDir, 'run.bat'));
    await file.writeAsString(
      <String>[
        '@echo off',
        'setlocal enabledelayedexpansion',
        '',
        'set RUNNER_JAR=%~dp0groovy-runner-0.1.0.jar',
        'set SCRIPT=%~1',
        'set PROFILE=%~2',
        'if "!PROFILE!"=="" set PROFILE=default',
        '',
        'if "!SCRIPT!"=="" (',
        '    echo Usage: run.bat ^<path-to-groovy-script^> [profile]',
        '    exit /b 1',
        ')',
        '',
        'java -jar "!RUNNER_JAR!" ^',
        '  --script "!SCRIPT!" ^',
        '  --objects "%~dp0ObjectRepository" ^',
        '  --variables "%~dp0Profiles\!PROFILE!.json"',
      ].join('\r\n'),
    );
  }

  static Future<void> _writeBuildMetadata(
    String outputDir, {
    required String projectName,
    required List<String> profiles,
    required String runnerJarName,
  }) async {
    final file = File(p.join(outputDir, 'build.json'));
    final metadata = <String, dynamic>{
      'name': projectName,
      'builtAt': DateTime.now().toIso8601String(),
      'profiles': profiles,
      'runnerJar': runnerJarName,
    };
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(metadata));
  }

  static Future<void> _makeExecutable(File file) async {
    if (!Platform.isWindows) {
      await Process.run('chmod', ['+x', file.path]);
    }
  }

  static Future<void> _zipDirectory(String sourceDir, String outputPath) async {
    final source = Directory(sourceDir);
    final result = await Process.run(
      'zip',
      ['-r', outputPath, p.basename(sourceDir)],
      workingDirectory: p.dirname(source.path),
    );
    if (result.exitCode != 0) {
      throw StateError('Failed to create zip: ${result.stderr}');
    }
  }
}
