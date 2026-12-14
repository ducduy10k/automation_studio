import '../../core/database/app_database.dart';
import '../../core/logging/logger.dart';

/// Initializes application-wide services before the UI is shown.
class AppInitializer {
  AppInitializer._();

  static Future<AppServices> initialize() async {
    AppLogger.info('Initializing application services...');
    final database = AppDatabase();
    AppLogger.info('Database initialized');
    return AppServices(database: database);
  }
}

/// Holds initialized application services.
class AppServices {
  const AppServices({required this.database});

  final AppDatabase database;
}
