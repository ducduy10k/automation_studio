import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/preferences.dart';

part 'preference_dao.g.dart';

/// Data access object for application preferences.
@DriftAccessor(tables: [Preferences])
class PreferenceDao extends DatabaseAccessor<AppDatabase>
    with _$PreferenceDaoMixin {
  PreferenceDao(super.db);

  /// Gets a preference value by key, returning null if not found.
  Future<String?> getPreference(String key) async {
    final row = await (select(preferences)
          ..where((p) => p.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  /// Sets a preference value.
  Future<void> setPreference(String key, String value) async {
    await into(preferences).insertOnConflictUpdate(
      PreferencesCompanion(
        key: Value(key),
        value: Value(value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Deletes a preference.
  Future<int> deletePreference(String key) {
    return (delete(preferences)..where((p) => p.key.equals(key))).go();
  }
}
