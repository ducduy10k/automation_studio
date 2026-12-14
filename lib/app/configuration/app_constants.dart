/// Application-wide constants.
class AppConstants {
  AppConstants._();

  static const String appName = 'Automation Studio';
  static const String appVersion = '0.1.0';

  // Project file names.
  static const String projectFileName = 'project.json';

  // Default directories inside a test project.
  static const String testCasesDir = 'TestCases';
  static const String testSuitesDir = 'TestSuites';
  static const String objectRepositoryDir = 'ObjectRepository';
  static const String testDataDir = 'TestData';
  static const String profilesDir = 'Profiles';
  static const String keywordsDir = 'Keywords';
  static const String apiCollectionsDir = 'APICollections';
  static const String reportsDir = 'Reports';

  // Timeouts.
  static const int defaultStepTimeoutMs = 30000;
  static const int defaultCommandTimeoutMs = 10000;
}
