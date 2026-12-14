import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Provider for the singleton application database.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
