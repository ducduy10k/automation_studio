import 'package:drift/drift.dart';

/// Recent projects stored for quick access.
class RecentProjects extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get path => text()();
  TextColumn get description => text().nullable()();
  TextColumn get platforms => text().nullable()();
  DateTimeColumn get openedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {path};
}
