import 'dart:io';

import 'package:drift/drift.dart';
import 'package:riverpod/riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/storage/local_storage.dart';
import '../models/project.dart';
import '../models/project_template.dart';
import '../services/project_template_service.dart';

/// Provider for the list of recently opened projects.
final recentProjectsProvider =
    StateNotifierProvider<RecentProjectsNotifier, List<Project>>((ref) {
  return RecentProjectsNotifier(ref);
});

/// Provider for the currently active project.
final currentProjectProvider =
    StateNotifierProvider<CurrentProjectNotifier, Project?>((ref) {
  return CurrentProjectNotifier(ref);
});

class RecentProjectsNotifier extends StateNotifier<List<Project>> {
  RecentProjectsNotifier(this.ref) : super(const []) {
    _loadRecentProjects();
  }

  final Ref ref;

  Future<void> _loadRecentProjects() async {
    final db = ref.read(appDatabaseProvider);
    final rows = await db.projectDao.getRecentProjects();
    state = rows.map(_rowToProject).toList();
  }

  Future<void> addProject(Project project) async {
    final db = ref.read(appDatabaseProvider);
    await db.projectDao.upsertRecentProject(
      RecentProjectsCompanion(
        id: Value(project.id),
        name: Value(project.name),
        path: Value(project.path),
        description: Value(project.description),
        platforms: Value(project.platforms.join(',')),
        openedAt: Value(DateTime.now()),
      ),
    );
    await _loadRecentProjects();
  }

  Future<void> removeProject(String path) async {
    final db = ref.read(appDatabaseProvider);
    await db.projectDao.deleteRecentProject(path);
    await _loadRecentProjects();
  }

  Project _rowToProject(RecentProject row) {
    return Project(
      id: row.id,
      name: row.name,
      path: row.path,
      description: row.description,
      platforms: row.platforms?.split(',').where((s) => s.isNotEmpty).toList() ??
          const [],
      createdAt: null,
      updatedAt: row.openedAt,
    );
  }
}

class CurrentProjectNotifier extends StateNotifier<Project?> {
  CurrentProjectNotifier(this.ref) : super(null);

  final Ref ref;

  Future<void> createProject({
    required String name,
    required String parentPath,
    required ProjectTemplate template,
    Map<String, String> defaultVariables = const {},
    bool includeExample = false,
  }) async {
    final project = await ProjectTemplateService.createProject(
      name: name,
      parentPath: parentPath,
      template: template,
      defaultVariables: defaultVariables,
      includeExample: includeExample,
    );
    state = project;
    await ref.read(recentProjectsProvider.notifier).addProject(project);
  }

  Future<void> openProject(String path) async {
    final projectFilePath = '$path/project.json';
    final file = File(projectFilePath);
    if (!await file.exists()) {
      throw Exception('Not a valid Automation Studio project: $projectFilePath not found');
    }

    final data = await LocalStorage.readJson(projectFilePath);
    final project = Project.fromJson(data);
    state = project;
    await ref.read(recentProjectsProvider.notifier).addProject(project);
  }

  void closeProject() {
    state = null;
  }
}
