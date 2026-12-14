import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart' as logging;
import 'package:path/path.dart' as p;

import '../../../core/interfaces/test_case.dart';
import '../../../features/object_repository/models/test_object.dart';
import '../../../features/test_suites/models/test_suite.dart';
import '../../../runtime/generators/groovy_code_generator.dart';
import '../../../runtime/generators/suite_code_generator.dart';

/// Exports keyword-driven test cases and object repository to Groovy scripts
/// that can be executed by the Java runner without the Flutter UI.
class GroovyExportService {
  GroovyExportService._();

  static final _logger = logging.Logger('GroovyExportService');

  /// Exports all test cases in [testCasesDir] to `.groovy` files in
  /// [outputDir].
  ///
  /// [objectRepository] is used to resolve object paths in generated scripts.
  static Future<List<File>> exportTestCases(
    String testCasesDir,
    String outputDir, {
    Map<String, TestObject>? objectRepository,
  }) async {
    final sourceDir = Directory(testCasesDir);
    final targetDir = Directory(outputDir);
    if (!await sourceDir.exists()) {
      throw ArgumentError('Test cases directory not found: $testCasesDir');
    }
    await targetDir.create(recursive: true);

    const generator = GroovyCodeGenerator();
    final exported = <File>[];

    await for (final entity in sourceDir.list(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;

      try {
        final content = await entity.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        final testCase = TestCase.fromJson(json);

        final script = generator.generate(
          testCase,
          objectRepository: objectRepository,
        );

        final relative = p.relative(entity.path, from: testCasesDir);
        final outputPath = p.join(
          targetDir.path,
          p.setExtension(relative, '.groovy'),
        );
        final outputFile = File(outputPath);
        await outputFile.create(recursive: true);
        await outputFile.writeAsString(script);
        exported.add(outputFile);
        _logger.info('Exported ${testCase.name} -> ${outputFile.path}');
      } on Exception catch (e) {
        _logger.warning('Failed to export ${entity.path}: $e');
      }
    }

    return exported;
  }

  /// Exports a single [TestCase] to [outputPath].
  static Future<File> exportTestCase(
    TestCase testCase,
    String outputPath, {
    Map<String, TestObject>? objectRepository,
  }) async {
    const generator = GroovyCodeGenerator();
    final script = generator.generate(
      testCase,
      objectRepository: objectRepository,
    );
    final file = File(outputPath);
    await file.create(recursive: true);
    await file.writeAsString(script);
    return file;
  }

  /// Exports all test suites in [testSuitesDir] to master `.groovy` files in
  /// [outputDir].
  ///
  /// [testCasesDir] is used to map test case ids to exported Groovy paths.
  static Future<List<File>> exportTestSuites(
    String testSuitesDir,
    String outputDir,
    String testCasesDir, {
    Map<String, TestObject>? objectRepository,
  }) async {
    final sourceDir = Directory(testSuitesDir);
    final targetDir = Directory(outputDir);
    if (!await sourceDir.exists()) return [];
    await targetDir.create(recursive: true);

    // Load all test cases to build an id -> exported path map.
    final testCasePaths = <String, String>{};
    final testCasesSource = Directory(testCasesDir);
    if (await testCasesSource.exists()) {
      await for (final entity in testCasesSource.list(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.json')) continue;
        try {
          final content = await entity.readAsString();
          final json = jsonDecode(content) as Map<String, dynamic>;
          final testCase = TestCase.fromJson(json);
          final relative = p.relative(entity.path, from: testCasesDir);
          final scriptPath = p.setExtension(relative, '.groovy');
          testCasePaths[testCase.id] = scriptPath;
        } on Exception catch (e) {
          _logger.warning('Failed to map test case ${entity.path}: $e');
        }
      }
    }

    const suiteGenerator = SuiteCodeGenerator();
    final exported = <File>[];

    await for (final entity in sourceDir.list(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;

      try {
        final content = await entity.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        final suite = TestSuite.fromJson(json);

        final paths = suite.testCaseIds
            .map((id) => testCasePaths[id])
            .whereType<String>()
            .toList();

        final script = suiteGenerator.generate(suite, testCasePaths: paths);

        final relative = p.relative(entity.path, from: testSuitesDir);
        final outputPath = p.join(
          targetDir.path,
          'Suites',
          p.setExtension(relative, '.groovy'),
        );
        final outputFile = File(outputPath);
        await outputFile.create(recursive: true);
        await outputFile.writeAsString(script);
        exported.add(outputFile);
        _logger.info('Exported suite ${suite.name} -> ${outputFile.path}');
      } on Exception catch (e) {
        _logger.warning('Failed to export suite ${entity.path}: $e');
      }
    }

    return exported;
  }
}
