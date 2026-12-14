import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/process/process_manager.dart';
import '../../web_drivers/services/chrome_for_testing_service.dart';
import '../models/diagnostic_item.dart';

/// Diagnoses the development and runtime environment.
///
/// Checks for required SDKs, runtimes and tools.
class EnvironmentDoctorService {
  const EnvironmentDoctorService();

  /// Runs all diagnostics and returns a report.
  Future<DiagnosticReport> diagnose() async {
    final items = await Future.wait([
      _checkFlutter(),
      _checkDart(),
      _checkNode(),
      _checkChrome(),
      _checkJavaRuntime(),
      _checkJavaHome(),
      _checkMaven(),
      _checkRunnerJar(),
      _checkAndroidHome(),
    ]);

    return DiagnosticReport(
      items: items,
      checkedAt: DateTime.now(),
    );
  }

  Future<DiagnosticItem> _checkFlutter() async {
    try {
      final result = await ProcessManager.run('flutter', const ['--version']);
      if (result.exitCode == 0) {
        return DiagnosticItem(
          id: 'flutter',
          name: 'Flutter SDK',
          status: DiagnosticStatus.ready,
          version: _extractFirstLine(result.stdout),
        );
      }
    } on Exception catch (e) {
      return DiagnosticItem(
        id: 'flutter',
        name: 'Flutter SDK',
        status: DiagnosticStatus.notInstalled,
        message: 'Flutter SDK not found: $e',
        remediation: 'Install Flutter from https://docs.flutter.dev/get-started',
      );
    }
    return const DiagnosticItem(
      id: 'flutter',
      name: 'Flutter SDK',
      status: DiagnosticStatus.notInstalled,
      remediation: 'Install Flutter from https://docs.flutter.dev/get-started',
    );
  }

  Future<DiagnosticItem> _checkDart() async {
    try {
      final result = await ProcessManager.run('dart', const ['--version']);
      if (result.exitCode == 0) {
        return DiagnosticItem(
          id: 'dart',
          name: 'Dart SDK',
          status: DiagnosticStatus.ready,
          version: _extractFirstLine(result.stdout),
        );
      }
    } on Exception catch (e) {
      return DiagnosticItem(
        id: 'dart',
        name: 'Dart SDK',
        status: DiagnosticStatus.notInstalled,
        message: 'Dart SDK not found: $e',
        remediation: 'Dart is bundled with Flutter SDK',
      );
    }
    return const DiagnosticItem(
      id: 'dart',
      name: 'Dart SDK',
      status: DiagnosticStatus.notInstalled,
      remediation: 'Dart is bundled with Flutter SDK',
    );
  }

  Future<DiagnosticItem> _checkNode() async {
    try {
      final result = await ProcessManager.run('node', const ['--version']);
      if (result.exitCode == 0) {
        return DiagnosticItem(
          id: 'node',
          name: 'Node.js',
          status: DiagnosticStatus.ready,
          version: _extractFirstLine(result.stdout),
        );
      }
    } on Exception catch (e) {
      return DiagnosticItem(
        id: 'node',
        name: 'Node.js',
        status: DiagnosticStatus.notInstalled,
        message: 'Node.js not found: $e',
        remediation: 'Install Node.js from https://nodejs.org',
      );
    }
    return const DiagnosticItem(
      id: 'node',
      name: 'Node.js',
      status: DiagnosticStatus.notInstalled,
      remediation: 'Install Node.js from https://nodejs.org',
    );
  }

  Future<DiagnosticItem> _checkChrome() async {
    // Prefer a managed Chrome for Testing bundle downloaded by the app.
    final managed = await ChromeForTestingService().getInstalled();
    if (managed != null) {
      return DiagnosticItem(
        id: 'chrome',
        name: 'Chrome / Chromium',
        status: DiagnosticStatus.ready,
        version: '${managed.version} (managed)',
      );
    }

    final executables = Platform.isLinux
        ? ['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser']
        : Platform.isMacOS
            ? ['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome']
            : [
                r'C:\Program Files\Google\Chrome\Application\chrome.exe',
                r'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe',
              ];

    for (final executable in executables) {
      try {
        final result = await ProcessManager.run(
          executable,
          const ['--version'],
          timeout: const Duration(seconds: 5),
        );
        if (result.exitCode == 0) {
          return DiagnosticItem(
            id: 'chrome',
            name: 'Chrome / Chromium',
            status: DiagnosticStatus.ready,
            version: _extractFirstLine(result.stdout),
          );
        }
      } on Exception {
        continue;
      }
    }

    return const DiagnosticItem(
      id: 'chrome',
      name: 'Chrome / Chromium',
      status: DiagnosticStatus.notInstalled,
      message: 'No Chrome or Chromium executable found',
      remediation:
          'Click "Update WebDrivers" to download Chrome for Testing automatically, or install Google Chrome/Chromium',
    );
  }

  Future<DiagnosticItem> _checkJavaHome() async {
    final javaHome = Platform.environment['JAVA_HOME'];
    if (javaHome == null || javaHome.isEmpty) {
      return const DiagnosticItem(
        id: 'java_home',
        name: 'JAVA_HOME',
        status: DiagnosticStatus.treatmentRequired,
        message: 'JAVA_HOME is not set',
        remediation: 'Install JDK and set JAVA_HOME environment variable',
      );
    }
    return DiagnosticItem(
      id: 'java_home',
      name: 'JAVA_HOME',
      status: DiagnosticStatus.ready,
      version: javaHome,
    );
  }

  Future<DiagnosticItem> _checkAndroidHome() async {
    final androidHome = Platform.environment['ANDROID_HOME'] ??
        Platform.environment['ANDROID_SDK_ROOT'];
    if (androidHome == null || androidHome.isEmpty) {
      return const DiagnosticItem(
        id: 'android_home',
        name: 'ANDROID_HOME',
        status: DiagnosticStatus.treatmentRequired,
        message: 'ANDROID_HOME is not set',
        remediation: 'Install Android SDK and set ANDROID_HOME environment variable',
      );
    }
    return DiagnosticItem(
      id: 'android_home',
      name: 'ANDROID_HOME',
      status: DiagnosticStatus.ready,
      version: androidHome,
    );
  }

  Future<DiagnosticItem> _checkJavaRuntime() async {
    try {
      final result = await ProcessManager.run('java', const ['-version']);
      final combined = '${result.stdout}\n${result.stderr}';
      if (result.exitCode == 0 &&
          !combined.contains('Unable to locate a Java Runtime')) {
        return DiagnosticItem(
          id: 'java_runtime',
          name: 'Java Runtime',
          status: DiagnosticStatus.ready,
          version: _extractFirstLine(combined),
        );
      }
    } on Exception {
      // Fall through to known paths.
    }

    final home = Platform.environment['HOME'];
    final candidates = <String>[
      if (Platform.isMacOS) ...[
        '/Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/temurin-21.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/zulu-17.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/zulu-21.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/jdk-17.jdk/Contents/Home/bin/java',
        '/Library/Java/JavaVirtualMachines/jdk-21.jdk/Contents/Home/bin/java',
        '/opt/homebrew/opt/openjdk/bin/java',
        '/opt/homebrew/opt/openjdk@17/bin/java',
        '/opt/homebrew/opt/openjdk@21/bin/java',
        '/usr/local/opt/openjdk/bin/java',
        '/usr/local/opt/openjdk@17/bin/java',
        '/usr/local/opt/openjdk@21/bin/java',
        if (home != null)
          '$home/.sdkman/candidates/java/current/bin/java',
      ] else if (Platform.isLinux) ...[
        '/usr/lib/jvm/java-17/bin/java',
        '/usr/lib/jvm/java-21/bin/java',
        '/usr/lib/jvm/default-java/bin/java',
      ] else if (Platform.isWindows) ...[
        r'C:\Program Files\Java\jdk-17\bin\java.exe',
        r'C:\Program Files\Eclipse Adoptium\jdk-17.0.0.35-hotspot\bin\java.exe',
      ],
    ];

    for (final candidate in candidates) {
      try {
        final result = await ProcessManager.run(
          candidate,
          const ['-version'],
          timeout: const Duration(seconds: 5),
        );
        if (result.exitCode == 0) {
          return DiagnosticItem(
            id: 'java_runtime',
            name: 'Java Runtime',
            status: DiagnosticStatus.ready,
            version: _extractFirstLine('${result.stdout}\n${result.stderr}'),
          );
        }
      } on Exception {
        continue;
      }
    }

    return const DiagnosticItem(
      id: 'java_runtime',
      name: 'Java Runtime',
      status: DiagnosticStatus.notInstalled,
      message: 'Java runtime not found or /usr/bin/java is the macOS stub',
      remediation: 'Install JDK 17 or later (e.g. brew install --cask temurin@17)',
    );
  }

  Future<DiagnosticItem> _checkMaven() async {
    try {
      final result = await ProcessManager.run('mvn', const ['-version']);
      if (result.exitCode == 0) {
        return DiagnosticItem(
          id: 'maven',
          name: 'Maven',
          status: DiagnosticStatus.ready,
          version: _extractFirstLine(result.stdout),
        );
      }
    } on Exception catch (e) {
      return DiagnosticItem(
        id: 'maven',
        name: 'Maven',
        status: DiagnosticStatus.notInstalled,
        message: 'Maven not found: $e',
        remediation: 'Install Maven (e.g. apt install maven) to build the Groovy runner',
      );
    }
    return const DiagnosticItem(
      id: 'maven',
      name: 'Maven',
      status: DiagnosticStatus.notInstalled,
      remediation: 'Install Maven (e.g. apt install maven) to build the Groovy runner',
    );
  }

  Future<DiagnosticItem> _checkRunnerJar() async {
    final envPath = Platform.environment['AUTOMATION_STUDIO_RUNNER_JAR'];
    if (envPath != null && envPath.isNotEmpty) {
      final file = File(envPath);
      if (await file.exists()) {
        return DiagnosticItem(
          id: 'runner_jar',
          name: 'Groovy Runner JAR',
          status: DiagnosticStatus.ready,
          version: envPath,
        );
      }
      return DiagnosticItem(
        id: 'runner_jar',
        name: 'Groovy Runner JAR',
        status: DiagnosticStatus.misconfigured,
        message: 'AUTOMATION_STUDIO_RUNNER_JAR is set but file does not exist: $envPath',
        remediation: 'Unset the variable or point it to an existing groovy-runner-0.1.0.jar',
      );
    }

    var dir = Directory.current;
    final seen = <String>{};
    while (true) {
      final current = dir.path;
      if (seen.contains(current)) break;
      seen.add(current);
      final candidate = p.join(current, 'tools', 'groovy-runner', 'target', 'groovy-runner-0.1.0.jar');
      if (await File(candidate).exists()) {
        return DiagnosticItem(
          id: 'runner_jar',
          name: 'Groovy Runner JAR',
          status: DiagnosticStatus.ready,
          version: candidate,
        );
      }
      final parent = dir.parent;
      if (parent.path == current) break;
      dir = parent;
    }

    return const DiagnosticItem(
      id: 'runner_jar',
      name: 'Groovy Runner JAR',
      status: DiagnosticStatus.notInstalled,
      message: 'groovy-runner-0.1.0.jar not found',
      remediation: 'Build it with: cd tools/groovy-runner && mvn clean package',
    );
  }

  String? _extractFirstLine(String output) {
    final trimmed = output.trim();
    if (trimmed.isEmpty) return null;
    final newlineIndex = trimmed.indexOf('\n');
    return newlineIndex == -1
        ? trimmed
        : trimmed.substring(0, newlineIndex).trim();
  }
}
