import 'dart:convert';
import 'dart:io';

import '../models/diagnostic_item.dart';

/// Lightweight environment diagnostics that can run from a plain Dart CLI
/// without depending on Flutter-specific packages such as path_provider.
class EnvironmentDoctorCliService {
  const EnvironmentDoctorCliService();

  Future<DiagnosticReport> diagnose() async {
    final items = await Future.wait([
      _checkFlutter(),
      _checkDart(),
      _checkGit(),
      _checkNode(),
      _checkChrome(),
      _checkChromeDriver(),
      _checkJavaRuntime(),
      _checkJavaHome(),
      _checkMaven(),
      _checkRunnerJar(),
      _checkAndroidHome(),
      _checkAdb(),
      _checkAppium(),
    ]);

    return DiagnosticReport(
      items: items,
      checkedAt: DateTime.now(),
    );
  }

  Future<DiagnosticItem> _checkFlutter() async {
    return _checkCommand('flutter', ['--version'], 'Flutter SDK',
        remediation: 'Install Flutter from https://docs.flutter.dev/get-started');
  }

  Future<DiagnosticItem> _checkDart() async {
    return _checkCommand('dart', ['--version'], 'Dart SDK',
        remediation: 'Dart is bundled with Flutter SDK');
  }

  Future<DiagnosticItem> _checkGit() async {
    return _checkCommand('git', ['--version'], 'Git',
        remediation: 'Install Git from https://git-scm.com');
  }

  Future<DiagnosticItem> _checkNode() async {
    return _checkCommand('node', ['--version'], 'Node.js',
        remediation: 'Install Node.js from https://nodejs.org');
  }

  Future<DiagnosticItem> _checkChrome() async {
    // Prefer a managed Chrome for Testing browser downloaded by the IDE.
    final managed = await _managedChromeExecutablePath();
    if (managed != null && await File(managed).exists()) {
      final result = await Process.run(managed, ['--version']);
      if (result.exitCode == 0) {
        return DiagnosticItem(
          id: 'chrome',
          name: 'Chrome / Chromium',
          status: DiagnosticStatus.ready,
          version: 'Chrome for Testing ${_extractFirstLine(result.stdout as String)}',
        );
      }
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
        final result = await Process.run(executable, ['--version']);
        if (result.exitCode == 0) {
          return DiagnosticItem(
            id: 'chrome',
            name: 'Chrome / Chromium',
            status: DiagnosticStatus.ready,
            version: _extractFirstLine(result.stdout as String),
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
      remediation: 'Install Google Chrome or open Automation Studio → Web Drivers to download Chrome for Testing',
    );
  }

  Future<DiagnosticItem> _checkChromeDriver() async {
    // Prefer a managed ChromeDriver downloaded by the IDE.
    final managed = await _managedChromeDriverPath();
    if (managed != null && await File(managed).exists()) {
      final result = await Process.run(managed, ['--version']);
      if (result.exitCode == 0) {
        return DiagnosticItem(
          id: 'chromedriver',
          name: 'ChromeDriver',
          status: DiagnosticStatus.ready,
          version: _extractFirstLine(result.stdout as String),
        );
      }
    }

    // Fall back to a chromedriver executable on PATH.
    return _checkCommand(
      'chromedriver',
      ['--version'],
      'ChromeDriver',
      remediation:
          'Open Automation Studio → Web Drivers and download Chrome for Testing, or install ChromeDriver from https://chromedriver.chromium.org',
    );
  }

  /// Reads the IDE-managed Chrome for Testing metadata file, if present.
  Future<Map<String, dynamic>?> _managedChromeForTestingMetadata() async {
    final home = Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'];

    final candidates = <String>[];

    if (Platform.isMacOS && home != null) {
      candidates.addAll([
        _pathJoin(
          home,
          'Library',
          'Application Support',
          'com.example.automationStudio',
          'drivers',
          'chrome-for-testing',
          'latest.json',
        ),
        _pathJoin(
          home,
          'Library',
          'Application Support',
          'automation_studio',
          'drivers',
          'chrome-for-testing',
          'latest.json',
        ),
      ]);
    } else if (Platform.isLinux && home != null) {
      candidates.add(
        _pathJoin(
          home,
          '.local',
          'share',
          'automation_studio',
          'drivers',
          'chrome-for-testing',
          'latest.json',
        ),
      );
    } else if (Platform.isWindows) {
      final appData = Platform.environment['APPDATA'];
      if (appData != null) {
        candidates.add(
          _pathJoin(
            appData,
            'automation_studio',
            'drivers',
            'chrome-for-testing',
            'latest.json',
          ),
        );
      }
    }

    for (final latestPath in candidates) {
      try {
        final file = File(latestPath);
        if (!await file.exists()) continue;
        return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      } on Exception {
        continue;
      }
    }

    return null;
  }

  Future<String?> _managedChromeExecutablePath() async {
    final metadata = await _managedChromeForTestingMetadata();
    final path = metadata?['chromeExecutable'] as String?;
    return path?.isNotEmpty == true ? path : null;
  }

  Future<String?> _managedChromeDriverPath() async {
    final metadata = await _managedChromeForTestingMetadata();
    final path = metadata?['chromedriverExecutable'] as String?;
    return path?.isNotEmpty == true ? path : null;
  }

  Future<DiagnosticItem> _checkJavaRuntime() async {
    try {
      final result = await Process.run('java', const ['-version']);
      final combined = '${result.stdout}\n${result.stderr}';
      if (result.exitCode == 0 &&
          !combined.contains('Unable to locate a Java Runtime')) {
        return DiagnosticItem(
          id: 'java_runtime',
          name: 'Java Runtime',
          status: DiagnosticStatus.ready,
          version: _extractFirstLine(result.stderr as String),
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
        final result = await Process.run(candidate, const ['-version']);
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

  Future<DiagnosticItem> _checkMaven() async {
    return _checkCommand('mvn', ['-version'], 'Maven',
        remediation: 'Install Maven (e.g. apt install maven) to build the Groovy runner');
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
      final candidate = _pathJoin(
        current,
        'tools',
        'groovy-runner',
        'target',
        'groovy-runner-0.1.0.jar',
      );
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

  Future<DiagnosticItem> _checkAdb() async {
    return _checkCommand(
      'adb',
      ['version'],
      'Android Debug Bridge (adb)',
      remediation: 'Install Android SDK platform-tools and add them to PATH',
    );
  }

  Future<DiagnosticItem> _checkAppium() async {
    return _checkCommand(
      'appium',
      ['--version'],
      'Appium',
      remediation: 'Install Appium with: npm install -g appium',
    );
  }

  Future<DiagnosticItem> _checkCommand(
    String command,
    List<String> args,
    String name, {
    required String remediation,
    bool useStderr = false,
  }) async {
    try {
      final result = await Process.run(command, args);
      if (result.exitCode == 0) {
        final stderrText = result.stderr as String;
        final stdoutText = result.stdout as String;
        final output = useStderr && stderrText.isNotEmpty ? stderrText : stdoutText;
        return DiagnosticItem(
          id: command,
          name: name,
          status: DiagnosticStatus.ready,
          version: _extractFirstLine(output),
        );
      }
    } on Exception catch (e) {
      return DiagnosticItem(
        id: command,
        name: name,
        status: DiagnosticStatus.notInstalled,
        message: '$name not found: $e',
        remediation: remediation,
      );
    }
    return DiagnosticItem(
      id: command,
      name: name,
      status: DiagnosticStatus.notInstalled,
      remediation: remediation,
    );
  }

  String _pathJoin(
    String part1,
    String part2, [
    String? part3,
    String? part4,
    String? part5,
    String? part6,
    String? part7,
  ]) {
    final separator = Platform.pathSeparator;
    final parts = [
      part1,
      part2,
      if (part3 != null) part3,
      if (part4 != null) part4,
      if (part5 != null) part5,
      if (part6 != null) part6,
      if (part7 != null) part7,
    ];
    return parts.join(separator);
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
