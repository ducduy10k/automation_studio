import 'dart:io';

import 'package:path/path.dart' as p;

/// Installs a command-line shortcut so users can type `automation_studio`
/// instead of the full path to the CLI binary.
///
/// Platform behaviour:
/// - macOS: creates a symlink in `/usr/local/bin/automation_studio`.
/// - Linux: creates a symlink in `~/.local/bin/automation_studio`.
/// - Windows: adds the install directory to the user PATH.
class CliShortcutService {
  CliShortcutService._();

  /// Returns the path to the headless CLI binary bundled with this app,
  /// or `null` if it cannot be located.
  static Future<String?> findCliBinary() async {
    try {
      final exePath = Platform.resolvedExecutable;
      final exeDir = p.dirname(exePath);

      if (Platform.isMacOS) {
        // macOS bundle: CLI lives next to the GUI executable.
        final candidate = p.join(exeDir, 'automation_studio_cli');
        if (await File(candidate).exists()) return candidate;
      } else if (Platform.isLinux) {
        // Linux bundle: CLI lives in cli/bin/ next to the GUI executable.
        final candidate = p.join(exeDir, 'cli', 'bin', 'automation_studio_cli');
        if (await File(candidate).exists()) return candidate;
      } else if (Platform.isWindows) {
        // Windows bundle: CLI lives next to the GUI executable.
        final candidate = p.join(exeDir, 'automation_studio_cli.exe');
        if (await File(candidate).exists()) return candidate;
      }
    } on Exception {
      // Ignore and return null.
    }
    return null;
  }

  /// Returns the location where the shortcut will be installed.
  static String? getShortcutPath() {
    if (Platform.isMacOS) {
      return '/usr/local/bin/automation_studio';
    } else if (Platform.isLinux) {
      final home = Platform.environment['HOME'];
      if (home == null || home.isEmpty) return null;
      return p.join(home, '.local', 'bin', 'automation_studio');
    }
    return null;
  }

  /// Checks whether the shortcut is already installed and points to the
  /// bundled CLI binary.
  static Future<bool> isInstalled() async {
    if (Platform.isWindows) {
      return _isWindowsPathEntryPresent();
    }

    final shortcutPath = getShortcutPath();
    if (shortcutPath == null) return false;

    final link = FileSystemEntity.typeSync(shortcutPath, followLinks: true);
    if (link == FileSystemEntityType.notFound) return false;

    final cliPath = await findCliBinary();
    if (cliPath == null) return false;

    try {
      final resolved = await File(shortcutPath).resolveSymbolicLinks();
      return p.equals(resolved, cliPath);
    } on Exception {
      return false;
    }
  }

  /// Installs the shortcut. Returns `true` on success.
  static Future<bool> install() async {
    final cliPath = await findCliBinary();
    if (cliPath == null) return false;

    if (Platform.isMacOS) {
      return _installMacOs(cliPath);
    } else if (Platform.isLinux) {
      return _installLinux(cliPath);
    } else if (Platform.isWindows) {
      return _installWindows(cliPath);
    }

    return false;
  }

  static Future<bool> _installMacOs(String cliPath) async {
    const linkPath = '/usr/local/bin/automation_studio';

    // Try a direct symlink first (works if /usr/local/bin is writable).
    final direct = await Process.run('ln', ['-sf', cliPath, linkPath]);
    if (direct.exitCode == 0) return true;

    // Fall back to an admin-privileged osascript prompt.
    final result = await Process.run('osascript', [
      '-e',
      'do shell script "ln -sf \\"$cliPath\\" \\"$linkPath\\"" with administrator privileges',
    ]);
    return result.exitCode == 0;
  }

  static Future<bool> _installLinux(String cliPath) async {
    final shortcutPath = getShortcutPath();
    if (shortcutPath == null) return false;

    final binDir = p.dirname(shortcutPath);
    await Directory(binDir).create(recursive: true);

    final result = await Process.run('ln', ['-sf', cliPath, shortcutPath]);
    return result.exitCode == 0;
  }

  static Future<bool> _installWindows(String cliPath) async {
    final cliDir = p.dirname(cliPath);

    // Use PowerShell to append the install directory to the user PATH.
    final script = '''
\$current = [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not (\$current -like "*\$cliDir*")) {
    [Environment]::SetEnvironmentVariable('Path', "\$current;$cliDir", 'User')
}
''';

    final result = await Process.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      script,
    ]);
    return result.exitCode == 0;
  }

  static Future<bool> _isWindowsPathEntryPresent() async {
    final cliPath = await findCliBinary();
    if (cliPath == null) return false;

    final cliDir = p.dirname(cliPath);
    final pathVar = Platform.environment['PATH'] ?? '';

    return pathVar
        .split(';')
        .map((e) => e.trim().toLowerCase())
        .contains(cliDir.toLowerCase());
  }
}
