import '../../../core/process/process_manager.dart';

/// Information about an Android device or emulator.
class AndroidDevice {
  const AndroidDevice({
    required this.serial,
    required this.model,
    required this.status,
    this.isEmulator = false,
  });

  final String serial;
  final String model;
  final String status;
  final bool isEmulator;
}

/// Discovers and manages Android devices via ADB.
class AndroidDeviceManager {
  AndroidDeviceManager._();

  /// Lists connected Android devices.
  static Future<List<AndroidDevice>> listDevices() async {
    try {
      final result = await ProcessManager.run('adb', const ['devices', '-l']);
      if (result.exitCode != 0) return const [];

      final devices = <AndroidDevice>[];
      final lines = result.stdout.split('\n');
      for (final line in lines.skip(1)) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        final parts = trimmed.split(RegExp(r'\s+'));
        if (parts.length < 2) continue;

        final serial = parts[0];
        final status = parts[1];
        final modelPart = parts.skip(2).firstWhere(
          (p) => p.startsWith('model:'),
          orElse: () => 'model:unknown',
        );
        final model = modelPart.replaceFirst('model:', '');
        final isEmulator = serial.startsWith('emulator-');

        devices.add(AndroidDevice(
          serial: serial,
          model: model,
          status: status,
          isEmulator: isEmulator,
        ));
      }
      return devices;
    } on Exception {
      return const [];
    }
  }
}
