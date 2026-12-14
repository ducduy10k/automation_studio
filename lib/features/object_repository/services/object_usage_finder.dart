import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../../core/interfaces/test_case.dart';
import '../../../../core/interfaces/test_step.dart';

/// A single usage of an object inside a test case.
class ObjectUsage {
  const ObjectUsage({
    required this.testCaseId,
    required this.testCaseName,
    required this.testCaseFilePath,
    required this.stepId,
    required this.keywordId,
    required this.listType,
    required this.stepIndex,
  });

  final String testCaseId;
  final String testCaseName;
  final String testCaseFilePath;
  final String stepId;
  final String keywordId;
  final String listType;
  final int stepIndex;
}

/// Scans the `TestCases` directory for any step that references [objectId].
Future<List<ObjectUsage>> findObjectUsages(
  String projectPath,
  String objectId,
) async {
  final dir = Directory(p.join(projectPath, 'TestCases'));
  if (!await dir.exists()) return const [];

  final usages = <ObjectUsage>[];
  await for (final entity in dir.list(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.json')) continue;

    TestCase testCase;
    try {
      final content = await entity.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      testCase = TestCase.fromJson(json);
    } on Exception {
      continue;
    }

    void scan(List<TestStep> steps, String listType) {
      for (var i = 0; i < steps.length; i++) {
        final step = steps[i];
        if (step.objectId == objectId) {
          usages.add(ObjectUsage(
            testCaseId: testCase.id,
            testCaseName: testCase.name,
            testCaseFilePath: entity.path,
            stepId: step.id,
            keywordId: step.keywordId,
            listType: listType,
            stepIndex: i,
          ));
        }
      }
    }

    scan(testCase.steps, 'main');
  }

  return usages;
}
