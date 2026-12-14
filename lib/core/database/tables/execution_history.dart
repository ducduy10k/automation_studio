import 'package:drift/drift.dart';

/// History of test executions.
class ExecutionHistory extends Table {
  TextColumn get runId => text()();
  TextColumn get projectId => text().nullable()();
  TextColumn get testCaseId => text().nullable()();
  TextColumn get testSuiteId => text().nullable()();
  TextColumn get status => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get reportPath => text().nullable()();

  @override
  Set<Column> get primaryKey => {runId};
}
