import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/projects.dart';

part 'project_dao.g.dart';

/// Data access object for recent projects.
@DriftAccessor(tables: [RecentProjects])
class ProjectDao extends DatabaseAccessor<AppDatabase> with _$ProjectDaoMixin {
  ProjectDao(super.db);

  /// Returns all recent projects ordered by last opened time.
  Future<List<RecentProject>> getRecentProjects() {
    return (select(recentProjects)
          ..orderBy([(p) => OrderingTerm.desc(p.openedAt)]))
        .get();
  }

  /// Adds or updates a recent project entry.
  Future<void> upsertRecentProject(RecentProjectsCompanion entry) async {
    await into(recentProjects).insertOnConflictUpdate(entry);
  }

  /// Removes a project from recent history.
  Future<int> deleteRecentProject(String path) {
    return (delete(recentProjects)..where((p) => p.path.equals(path))).go();
  }

  /// Clears all recent project history.
  Future<int> clearRecentProjects() {
    return delete(recentProjects).go();
  }
}
