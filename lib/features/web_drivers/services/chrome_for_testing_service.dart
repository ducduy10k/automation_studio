import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:logging/logging.dart' as logging;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/chrome_for_testing_installation.dart';

/// Downloads and manages a self-contained Chrome for Testing + ChromeDriver
/// bundle so users do not have to install Chrome manually.
class ChromeForTestingService {
  ChromeForTestingService([Dio? dio]) : _dio = dio ?? Dio();

  final Dio _dio;
  final _logger = logging.Logger('ChromeForTestingService');

  static const _manifestUrl =
      'https://googlechromelabs.github.io/chrome-for-testing/last-known-good-versions-with-downloads.json';

  Future<String> get _driversDir async {
    final appDir = await getApplicationSupportDirectory();
    return p.join(appDir.path, 'drivers', 'chrome-for-testing');
  }

  /// Returns the currently installed managed browser, or null if none exists.
  Future<ChromeForTestingInstallation?> getInstalled() async {
    try {
      final file = File(p.join(await _driversDir, 'latest.json'));
      if (!await file.exists()) return null;

      final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final installation = ChromeForTestingInstallation.fromJson(json);

      // Verify the binaries are still on disk.
      if (!File(installation.chromeExecutable).existsSync()) return null;
      if (!File(installation.chromedriverExecutable).existsSync()) return null;

      return installation;
    } on Exception catch (e) {
      _logger.warning('Failed to read installed Chrome for Testing metadata: $e');
      return null;
    }
  }

  /// Downloads the latest Stable Chrome for Testing + matching ChromeDriver.
  Future<ChromeForTestingInstallation> update({
    void Function(int percent)? onProgress,
    void Function(String message)? onStatus,
  }) async {
    onStatus?.call('Detecting platform...');
    final platform = await _detectPlatform();
    _logger.info('Detected platform: $platform');
    onStatus?.call('Platform: $platform');

    onStatus?.call('Fetching Chrome for Testing versions...');
    final manifest = await _fetchManifest();
    final channel = manifest['channels']['Stable'] as Map<String, dynamic>;
    final version = channel['version'] as String;
    final downloads = channel['downloads'] as Map<String, dynamic>;

    _logger.info('Latest stable Chrome for Testing version: $version');
    onStatus?.call('Latest stable version: $version');

    final chromeDownload = _pickDownload(
      downloads['chrome'] as List<dynamic>,
      platform,
    );
    final driverDownload = _pickDownload(
      downloads['chromedriver'] as List<dynamic>,
      platform,
    );

    if (chromeDownload == null || driverDownload == null) {
      throw Exception(
        'No Chrome for Testing download available for platform "$platform"',
      );
    }

    final baseDir = p.join(await _driversDir, version, platform);
    await Directory(baseDir).create(recursive: true);

    final chromeZip = p.join(baseDir, 'chrome.zip');
    final driverZip = p.join(baseDir, 'chromedriver.zip');

    _logger.info('Downloading Chrome from ${chromeDownload['url']}');
    onStatus?.call('Downloading Chrome...');
    await _downloadFile(
      chromeDownload['url'] as String,
      chromeZip,
      onProgress: (received, total) {
        if (total > 0) {
          onProgress?.call((received * 50 / total).round());
        }
      },
    );

    _logger.info('Extracting Chrome...');
    onStatus?.call('Extracting Chrome...');
    await _extractZip(chromeZip, baseDir);

    _logger.info('Downloading ChromeDriver from ${driverDownload['url']}');
    onStatus?.call('Downloading ChromeDriver...');
    await _downloadFile(
      driverDownload['url'] as String,
      driverZip,
      onProgress: (received, total) {
        if (total > 0) {
          onProgress?.call(50 + (received * 50 / total).round());
        }
      },
    );

    _logger.info('Extracting ChromeDriver...');
    onStatus?.call('Extracting ChromeDriver...');
    await _extractZip(driverZip, baseDir);

    final chromeExecutable = _chromeExecutablePath(baseDir, platform);
    final chromedriverExecutable = _chromedriverExecutablePath(baseDir, platform);

    // Ensure executables are executable on Unix-like systems.
    if (!Platform.isWindows) {
      await Process.run('chmod', ['+x', chromeExecutable]);
      await Process.run('chmod', ['+x', chromedriverExecutable]);
    }

    final installation = ChromeForTestingInstallation(
      version: version,
      platform: platform,
      chromeExecutable: chromeExecutable,
      chromedriverExecutable: chromedriverExecutable,
      downloadedAt: DateTime.now(),
    );

    final latestFile = File(p.join(await _driversDir, 'latest.json'));
    await latestFile.writeAsString(
      const JsonEncoder.withIndent('  ').convert(installation.toJson()),
    );

    // Clean up downloaded archives to save disk space.
    try {
      await File(chromeZip).delete();
    } catch (_) {}
    try {
      await File(driverZip).delete();
    } catch (_) {}

    onStatus?.call('Chrome $version installed');
    onProgress?.call(100);

    return installation;
  }

  Future<Map<String, dynamic>> _fetchManifest() async {
    final response = await _dio.get<Map<String, dynamic>>(_manifestUrl);
    final data = response.data;
    if (data == null) {
      throw Exception('Chrome for Testing manifest returned empty data');
    }
    return data;
  }

  Map<String, dynamic>? _pickDownload(List<dynamic> entries, String platform) {
    for (final entry in entries) {
      final map = entry as Map<String, dynamic>;
      if (map['platform'] == platform) return map;
    }
    return null;
  }

  Future<void> _downloadFile(
    String url,
    String savePath, {
    required void Function(int received, int total) onProgress,
  }) async {
    await _dio.download(
      url,
      savePath,
      onReceiveProgress: (received, total) {
        onProgress(received, total == -1 ? 0 : total);
      },
    );
  }

  Future<void> _extractZip(String zipPath, String destDir) async {
    final bytes = await File(zipPath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    for (final file in archive) {
      final filePath = p.join(destDir, file.name);
      if (file.isFile) {
        final data = file.content as List<int>;
        final outFile = File(filePath);
        await outFile.create(recursive: true);
        await outFile.writeAsBytes(data, flush: true);

        // Preserve executable permissions when present.
        if (!Platform.isWindows) {
          final mode = file.mode;
          if ((mode & 0x49) != 0) {
            await Process.run('chmod', ['+x', filePath]);
          }
        }
      } else {
        await Directory(filePath).create(recursive: true);
      }
    }
  }

  Future<String> _detectPlatform() async {
    if (Platform.isMacOS) {
      final arch = await _unameM();
      return arch == 'arm64' ? 'mac-arm64' : 'mac-x64';
    }
    if (Platform.isLinux) {
      // Chrome for Testing currently only publishes linux64.
      return 'linux64';
    }
    if (Platform.isWindows) {
      final arch = Platform.environment['PROCESSOR_ARCHITECTURE'] ?? '';
      return arch.toLowerCase().contains('64') ? 'win64' : 'win32';
    }
    throw UnsupportedError(
      'Unsupported platform: ${Platform.operatingSystem}',
    );
  }

  Future<String> _unameM() async {
    final result = await Process.run('uname', ['-m']);
    return result.stdout.toString().trim();
  }

  String _chromeExecutablePath(String baseDir, String platform) {
    if (platform.startsWith('mac')) {
      return p.join(
        baseDir,
        'Google Chrome for Testing.app',
        'Contents',
        'MacOS',
        'Google Chrome for Testing',
      );
    }
    if (platform.startsWith('linux')) {
      return p.join(baseDir, 'chrome-linux', 'chrome');
    }
    if (platform == 'win64') {
      return p.join(baseDir, 'chrome-win64', 'chrome.exe');
    }
    return p.join(baseDir, 'chrome-win', 'chrome.exe');
  }

  String _chromedriverExecutablePath(String baseDir, String platform) {
    if (platform == 'mac-arm64') {
      return p.join(baseDir, 'chromedriver-mac-arm64', 'chromedriver');
    }
    if (platform == 'mac-x64') {
      return p.join(baseDir, 'chromedriver-mac-x64', 'chromedriver');
    }
    if (platform.startsWith('linux')) {
      return p.join(baseDir, 'chromedriver-linux64', 'chromedriver');
    }
    if (platform == 'win64') {
      return p.join(baseDir, 'chromedriver-win64', 'chromedriver.exe');
    }
    return p.join(baseDir, 'chromedriver-win32', 'chromedriver.exe');
  }
}
