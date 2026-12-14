// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'project_dao.dart';

// ignore_for_file: type=lint
mixin _$ProjectDaoMixin on DatabaseAccessor<AppDatabase> {
  $RecentProjectsTable get recentProjects => attachedDatabase.recentProjects;
  ProjectDaoManager get managers => ProjectDaoManager(this);
}

class ProjectDaoManager {
  final _$ProjectDaoMixin _db;
  ProjectDaoManager(this._db);
  $$RecentProjectsTableTableManager get recentProjects =>
      $$RecentProjectsTableTableManager(
          _db.attachedDatabase, _db.recentProjects);
}
