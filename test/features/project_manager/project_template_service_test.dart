import 'dart:io';

import 'package:automation_studio/features/project_manager/models/project_template.dart';
import 'package:automation_studio/features/project_manager/services/project_template_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void _ensureBinding() {
  TestWidgetsFlutterBinding.ensureInitialized();
}

void main() {
  group('ProjectTemplateService', () {
    late Directory tempDir;

    setUp(() {
      _ensureBinding();
      tempDir = Directory.systemTemp.createTempSync('project_template_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('creates a blank project with standard folders', () async {
      final project = await ProjectTemplateService.createProject(
        name: 'Blank Project',
        parentPath: tempDir.path,
        template: ProjectTemplate.all.first,
      );

      expect(project.name, 'Blank Project');
      expect(Directory(project.path).existsSync(), true);
      expect(File(p.join(project.path, 'project.json')).existsSync(), true);
      expect(File(p.join(project.path, 'README.md')).existsSync(), true);

      for (final folder in [
        'TestCases',
        'ObjectRepository',
        'Profiles',
        'Reports',
        'DataFiles',
        'Keywords',
        'TestSuites',
        'TestListeners',
        'Checkpoints',
        'Include',
        'Plugins',
      ]) {
        expect(Directory(p.join(project.path, folder)).existsSync(), true);
      }

      expect(File(p.join(project.path, '.gitignore')).existsSync(), true);
      expect(File(p.join(project.path, 'build.gradle')).existsSync(), true);
      expect(File(p.join(project.path, 'console.properties')).existsSync(), true);
    });

    test('creates a web example project with sample test case', () async {
      final template = ProjectTemplate.all.firstWhere((t) => t.id == 'example-web');
      final project = await ProjectTemplateService.createProject(
        name: 'Web Example',
        parentPath: tempDir.path,
        template: template,
      );

      expect(project.platforms, contains('web'));
      final objectRepo = Directory(p.join(project.path, 'ObjectRepository'));
      final testCases = Directory(p.join(project.path, 'TestCases'));
      expect(objectRepo.listSync().isNotEmpty, true);
      expect(testCases.listSync().isNotEmpty, true);
    });

    test('creates a mobile project with bundled example APK and login test when includeExample is true', () async {
      final template = ProjectTemplate.all.firstWhere((t) => t.id == 'example-mobile');
      final project = await ProjectTemplateService.createProject(
        name: 'Mobile Example',
        parentPath: tempDir.path,
        template: template,
        includeExample: true,
      );

      expect(project.platforms, contains('mobile'));

      final apkFile = File(p.join(project.path, 'apps', 'mobile_demo_app.apk'));
      expect(apkFile.existsSync(), true);
      expect(apkFile.lengthSync() > 0, true);

      final objectRepo = Directory(p.join(project.path, 'ObjectRepository'));
      final testCases = Directory(p.join(project.path, 'TestCases'));
      expect(objectRepo.listSync().length, greaterThanOrEqualTo(4));
      expect(testCases.listSync().isNotEmpty, true);

      final testCaseFile = File(p.join(project.path, 'TestCases', 'mobile_login_example.json'));
      expect(testCaseFile.existsSync(), true);
    });
  });
}
