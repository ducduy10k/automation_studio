import 'package:riverpod/riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

/// Provider for execution history entries.
final executionHistoryProvider = FutureProvider<List<ExecutionHistoryData>>(
  (ref) async {
    final db = ref.watch(appDatabaseProvider);
    return db.select(db.executionHistory).get();
  },
);

