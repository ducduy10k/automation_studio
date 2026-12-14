import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart' as logging;

import '../../core/errors/failure.dart';
import '../../core/process/process_manager.dart';

/// Information about an available browser.
class BrowserInfo {
  const BrowserInfo({
    required this.executable,
    required this.name,
    this.version,
  });

  final String executable;
  final String name;
  final String? version;
}

/// Manages browser lifecycle for Web Automation.
class BrowserManager {
  BrowserManager._();

  static final _logger = logging.Logger('BrowserManager');
  static final _processes = <String, String>{}; // wsUrl -> processId

  /// Discovers installed Chromium-based browsers.
  static List<BrowserInfo> discoverBrowsers() {
    final browsers = <BrowserInfo>[];

    // Allow users to override the browser via environment variable.
    final envChrome = Platform.environment['AUTOMATION_STUDIO_CHROME'];
    if (envChrome != null && envChrome.isNotEmpty && File(envChrome).existsSync()) {
      browsers.add(BrowserInfo(executable: envChrome, name: _browserName(envChrome)));
    }

    // Also consider binaries available on PATH.
    final pathBinaries = _findInPath(['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser', 'msedge']);
    for (final path in pathBinaries) {
      browsers.add(BrowserInfo(executable: path, name: _browserName(path)));
    }

    if (Platform.isLinux) {
      const candidates = [
        '/usr/bin/google-chrome',
        '/usr/bin/google-chrome-stable',
        '/usr/bin/chromium',
        '/usr/bin/chromium-browser',
        '/snap/bin/chromium',
        '/opt/google/chrome/google-chrome',
        '/opt/google/chrome/chrome',
      ];
      for (final path in candidates) {
        if (File(path).existsSync()) {
          browsers.add(BrowserInfo(executable: path, name: _browserName(path)));
        }
      }
    } else if (Platform.isMacOS) {
      final home = Platform.environment['HOME'] ?? '';
      final candidates = [
        // Chrome for Testing is the most stable choice for automation on macOS.
        '/Applications/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing',
        '$home/Applications/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing',
        '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
        '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
        '/Applications/Chromium.app/Contents/MacOS/Chromium',
        if (home.isNotEmpty)
          '$home/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
        if (home.isNotEmpty)
          '$home/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
        if (home.isNotEmpty)
          '$home/Applications/Chromium.app/Contents/MacOS/Chromium',
      ];
      for (final path in candidates) {
        if (File(path).existsSync()) {
          browsers.add(BrowserInfo(executable: path, name: _browserName(path)));
        }
      }
    } else if (Platform.isWindows) {
      const candidates = [
        r'C:\Program Files\Google\Chrome\Application\chrome.exe',
        r'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe',
        r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
        r'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
      ];
      for (final path in candidates) {
        if (File(path).existsSync()) {
          browsers.add(BrowserInfo(executable: path, name: _browserName(path)));
        }
      }
    }

    return browsers;
  }

  static String _browserName(String path) {
    final lower = path.toLowerCase();
    if (lower.contains('edge')) return 'Microsoft Edge';
    if (lower.contains('chromium')) return 'Chromium';
    if (lower.contains('testing')) return 'Chrome for Testing';
    return 'Google Chrome';
  }

  static List<String> _findInPath(List<String> names) {
    final results = <String>[];
    final pathEnv = Platform.environment['PATH'] ?? '';
    final pathSeparator = Platform.isWindows ? ';' : ':';
    final paths = pathEnv.split(pathSeparator).where((p) => p.isNotEmpty);
    for (final dir in paths) {
      for (final name in names) {
        final executableName = Platform.isWindows ? '$name.exe' : name;
        final fullPath = '$dir${Platform.pathSeparator}$executableName';
        if (File(fullPath).existsSync() && !results.contains(fullPath)) {
          results.add(fullPath);
        }
      }
    }
    return results;
  }

  /// Launches a browser with remote debugging and returns the CDP WebSocket URL.
  static Future<String> launch({
    required String executable,
    String? userDataDir,
    bool headless = false,
    int remoteDebuggingPort = 0,
    String? initialUrl,
    List<String> extraArgs = const [],
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final tempDir = Directory.systemTemp.createTempSync('automation_studio_');
    final profileDir = userDataDir ?? tempDir.path;

    // Use a free port unless the caller explicitly asked for a fixed one.
    final port = remoteDebuggingPort == 0 ? await _findFreePort() : remoteDebuggingPort;

    final envExtraArgs = Platform.environment['AUTOMATION_STUDIO_CHROME_ARGS']
            ?.split(' ')
            .where((s) => s.isNotEmpty)
            .toList() ??
        const <String>[];

    final arguments = <String>[
      '--remote-debugging-port=$port',
      '--user-data-dir=$profileDir',
      '--no-first-run',
      '--no-default-browser-check',
      '--disable-default-apps',
      '--disable-background-timer-throttling',
      '--disable-renderer-backgrounding',
      '--disable-backgrounding-occluded-windows',
      // Stability / crash reporter flags for automation environments.
      '--disable-crashpad',
      '--disable-crash-reporter',
      '--disable-breakpad',
      '--disable-features=CrashpadForSandbox,CleanupSessionCookies,site-per-process,OOPIF',
      '--disable-site-isolation-trials',
      // Sandbox flags required for many headless / CI / container / macOS environments.
      if (Platform.isLinux || Platform.isMacOS) ...[
        '--no-sandbox',
        '--disable-setuid-sandbox',
        '--no-zygote',
      ],
      if (Platform.isLinux) '--disable-dev-shm-usage',
      if (headless) '--headless=new',
      ...extraArgs,
      ...envExtraArgs,
      initialUrl ?? 'about:blank',
    ];

    _logger.info('Launching browser: $executable ${arguments.join(' ')}');

    final wsUrlCompleter = Completer<String>();
    final earlyExit = Completer<int>();
    final stderrLines = <String>[];
    final stdoutLines = <String>[];

    late final String processId;
    try {
      processId = await ProcessManager.start(
        executable: executable,
        arguments: arguments,
        onStdout: (line) {
          stdoutLines.add(line);
          _logger.fine('browser stdout: $line');
        },
        onStderr: (line) {
          stderrLines.add(line);
          _logger.fine('browser stderr: $line');

          // Chrome prints "DevTools listening on ws://..." to stderr. We used
          // to connect to that URL directly, but it is a *browser-level* endpoint
          // that does not support page domains such as Runtime/DOM/Page. We now
          // obtain a *page-level* WebSocket URL from /json/list instead.
        },
        onExit: (exitCode) {
          _logger.info('Browser process exited with code $exitCode');
          if (!earlyExit.isCompleted) {
            earlyExit.complete(exitCode);
          }
        },
      );
    } on ProcessFailure catch (e) {
      throw AutomationFailure(
        message: 'Failed to launch browser: ${e.message}',
        details: e.details,
      );
    }

    try {
      final wsUrl = await _waitForDebugger(
        port: port,
        timeout: timeout,
        wsUrlCompleter: wsUrlCompleter,
        earlyExit: earlyExit,
        stderrLines: stderrLines,
      );
      _processes[wsUrl] = processId;
      return wsUrl;
    } on AutomationFailure catch (e) {
      // Make sure we do not leak the browser process on failure.
      await ProcessManager.kill(processId);
      rethrow;
    }
  }

  /// Waits for the browser's HTTP debugger endpoint and returns the WebSocket URL.
  static Future<String> _waitForDebugger({
    required int port,
    required Duration timeout,
    required Completer<String> wsUrlCompleter,
    required Completer<int> earlyExit,
    required List<String> stderrLines,
  }) async {
    final timer = Timer(timeout, () {
      if (!wsUrlCompleter.isCompleted) {
        wsUrlCompleter.completeError(
          const AutomationFailure(
            message: 'Browser debugger endpoint did not become available in time',
            code: 'BROWSER_STARTUP_TIMEOUT',
          ),
        );
      }
    });

    // Poll the HTTP endpoint in parallel with stderr parsing.
    final pollFuture = _pollDebuggerEndpoint(port, wsUrlCompleter);

    try {
      final wsUrl = await wsUrlCompleter.future;
      timer.cancel();
      _logger.info('Found CDP WebSocket URL: $wsUrl');
      return wsUrl;
    } on AutomationFailure {
      timer.cancel();
      if (earlyExit.isCompleted) {
        final code = await earlyExit.future;
        final stderr = stderrLines.join('\n');
        final hints = <String>[
          'Browser process exited early (exit code $code).',
          '',
          'Stderr:',
          stderr,
          '',
          'Troubleshooting:',
          '- On macOS the bundled Google Chrome often refuses to launch from a sandboxed app.',
          '  Install "Google Chrome for Testing" (recommended):',
          '  https://googlechromelabs.github.io/chrome-for-testing/',
          '  The app will auto-detect it at /Applications/Google Chrome for Testing.app',
          '- Or set a custom browser path: export AUTOMATION_STUDIO_CHROME=/path/to/Chromium',
          '- Or add extra flags: export AUTOMATION_STUDIO_CHROME_ARGS="--no-sandbox --disable-gpu --no-zygote"',
          '- Make sure the browser binary is not damaged and can be opened from Finder/Applications.',
        ];
        throw AutomationFailure(
          message: hints.join('\n'),
          code: 'BROWSER_EXITED_EARLY',
        );
      }
      rethrow;
    } finally {
      // Stop the poller; ignore any pending work.
      pollFuture.ignore();
    }
  }

  static Future<void> _pollDebuggerEndpoint(
    int port,
    Completer<String> completer,
  ) async {
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    final client = HttpClient();

    while (DateTime.now().isBefore(deadline) && !completer.isCompleted) {
      try {
        final wsUrl = await _fetchPageDebuggerUrl(client, port);
        if (wsUrl != null && wsUrl.isNotEmpty && !completer.isCompleted) {
          completer.complete(wsUrl);
        }
      } on Exception {
        // Browser not ready yet; keep polling.
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }

    client.close();
  }

  /// Fetches a *page-level* WebSocket debugger URL from the browser.
  ///
  /// Browser-level URLs (from /json/version or stderr) do not support page
  /// domains such as Runtime, DOM and Page, so we must connect to a tab.
  static Future<String?> _fetchPageDebuggerUrl(HttpClient client, int port) async {
    // 1. List existing targets and pick the first page.
    final listRequest = await client.getUrl(
      Uri.parse('http://localhost:$port/json/list'),
    );
    final listResponse = await listRequest.close().timeout(const Duration(seconds: 2));
    if (listResponse.statusCode == 200) {
      final body = await listResponse.transform(utf8.decoder).join();
      final targets = jsonDecode(body) as List<dynamic>;
      for (final target in targets.cast<Map<String, dynamic>>()) {
        final type = target['type'] as String?;
        final wsUrl = target['webSocketDebuggerUrl'] as String?;
        if (type == 'page' && wsUrl != null && wsUrl.isNotEmpty) {
          _logger.info('Found page-level CDP WebSocket URL: $wsUrl');
          return wsUrl;
        }
      }
    }

    // 2. Chrome is ready but has no page target yet; create one.
    _logger.info('No page target found; creating a new tab');
    final newRequest = await client.putUrl(
      Uri.parse('http://localhost:$port/json/new'),
    );
    final newResponse = await newRequest.close().timeout(const Duration(seconds: 2));
    if (newResponse.statusCode == 200) {
      final body = await newResponse.transform(utf8.decoder).join();
      final target = jsonDecode(body) as Map<String, dynamic>;
      final wsUrl = target['webSocketDebuggerUrl'] as String?;
      if (wsUrl != null && wsUrl.isNotEmpty) {
        _logger.info('Created new page-level CDP WebSocket URL: $wsUrl');
        return wsUrl;
      }
    }

    return null;
  }

  static Future<int> _findFreePort() async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    _logger.fine('Allocated free port: $port');
    return port;
  }

  /// Kills a browser process associated with the given CDP WebSocket URL.
  static Future<void> close(String wsUrl) async {
    final processId = _processes.remove(wsUrl);
    if (processId != null) {
      await ProcessManager.kill(processId);
    }
  }
}
