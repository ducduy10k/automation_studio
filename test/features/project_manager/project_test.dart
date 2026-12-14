import 'package:automation_studio/features/project_manager/models/project.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Project', () {
    test('should create a project with generated id and timestamps', () {
      final project = Project.create(
        name: 'Web Regression',
        path: '/tmp/projects/web-regression',
        description: 'Regression suite for web app',
        platforms: const [ProjectPlatforms.web, ProjectPlatforms.api],
      );

      expect(project.name, 'Web Regression');
      expect(project.path, '/tmp/projects/web-regression');
      expect(project.platforms, const [ProjectPlatforms.web, ProjectPlatforms.api]);
      expect(project.id.isNotEmpty, true);
      expect(project.createdAt, isNotNull);
      expect(project.updatedAt, isNotNull);
    });

    test('should serialize to and from JSON', () {
      final project = Project.create(
        name: 'Mobile Smoke',
        path: '/tmp/projects/mobile-smoke',
        platforms: const [ProjectPlatforms.mobile],
      );

      final json = project.toJson();
      final restored = Project.fromJson(json);

      expect(restored.id, project.id);
      expect(restored.name, project.name);
      expect(restored.path, project.path);
      expect(restored.platforms, project.platforms);
    });

    test('copyWith updates fields and timestamp', () async {
      final project = Project.create(name: 'Old', path: '/tmp/old');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final updated = project.copyWith(name: 'New');

      expect(updated.name, 'New');
      expect(updated.id, project.id);
      expect(updated.updatedAt!.isAfter(project.updatedAt!), true);
    });
  });
}
