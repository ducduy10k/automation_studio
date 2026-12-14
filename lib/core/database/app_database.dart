import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';

import 'daos/preference_dao.dart';
import 'daos/project_dao.dart';
import 'tables/execution_history.dart';
import 'tables/preferences.dart';
import 'tables/projects.dart';

part 'app_database.g.dart';

/// Main application database using Drift + SQLite.
@DriftDatabase(
  tables: [RecentProjects, Preferences, ExecutionHistory],
  daos: [ProjectDao, PreferenceDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'AutomationStudio', 'app.db'));
    await file.parent.create(recursive: true);

    if (Platform.isAndroid) {
      await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();
    }

    return NativeDatabase.createInBackground(file);
  });
}
