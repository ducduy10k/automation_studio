import 'dart:convert';
import 'dart:io';

import 'package:automation_studio/core/interfaces/test_case.dart';
import 'package:automation_studio/features/profiles/models/execution_profile.dart';
import 'package:automation_studio/features/project_manager/models/project.dart';
import 'package:automation_studio/features/test_suites/models/test_suite.dart';
import 'package:automation_studio/runtime/generators/groovy_code_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('skill-generated projects load through IDE models and generate Groovy', () async {
    final temp = await Directory.systemTemp.createTemp('as_skill_compat_');
    addTearDown(() => temp.delete(recursive: true));
    for (final platform in ['web', 'mobile', 'api']) {
      final root = '${temp.path}/$platform';
      final result = await Process.run('python3', [
        'skills/automation-studio-project/scripts/project_tool.py',
        'init', root, '--platform', platform,
        if (platform == 'mobile') ...['--app-id', 'com.example.fixture']
        else ...['--url', 'http://127.0.0.1:12345/fixture'],
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      Future<Map<String, dynamic>> read(String relative) async =>
          jsonDecode(await File('$root/$relative').readAsString()) as Map<String, dynamic>;
      final project = Project.fromJson(await read('project.json'));
      final profile = ExecutionProfile.fromJson(await read('Profiles/default.json'));
      final testcase = TestCase.fromJson(await read('TestCases/$platform-smoke.json'));
      final suite = TestSuite.fromJson(await read('TestSuites/smoke.json'));
      expect(project.path, await Directory(root).resolveSymbolicLinks());
      expect(profile.variables, isEmpty);
      expect(suite.testCaseIds, [testcase.id]);
      expect(testcase.scriptLanguage, ScriptLanguage.keywordDriven);
      final source = const GroovyCodeGenerator().generate(testcase);
      expect(source, contains('log.success'));
      if (platform == 'mobile') {
        expect(source, contains("Mobile.startExistingApplication('com.example.fixture', [noReset: true])"));
        expect(source, isNot(contains('vars.deviceName')));
        expect(source, isNot(contains('vars.mobilePlatform')));
      }
    }
  });
}
