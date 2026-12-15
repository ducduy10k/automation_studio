import 'dart:convert';
import 'dart:io';

import '../../../core/process/process_manager.dart';
import '../models/device_info.dart';
import 'ios_device_discovery.dart';

/// Discovers connected Android/iOS devices and running simulators.
class DeviceDiscoveryService {
  DeviceDiscoveryService._();

  /// Returns the list of available devices for the given platform.
  /// [platform] should be 'Android' or 'iOS'.
  static Future<List<DeviceInfo>> discoverDevices(String platform) async {
    final normalized = platform.toLowerCase();
    if (normalized == 'android') {
      return _discoverAndroidDevices();
    }
    if (normalized == 'ios') {
      return _discoverIosDevices();
    }
    return [];
  }

  static Future<List<DeviceInfo>> _discoverAndroidDevices() async {
    final devices = <DeviceInfo>[];
    try {
      final result = await ProcessManager.run(
        'adb',
        ['devices', '-l'],
        timeout: const Duration(seconds: 10),
      );
      if (result.exitCode != 0) return devices;

      final lines = LineSplitter.split(result.stdout);
      for (final line in lines) {
        // Skip header and empty lines.
        if (line.isEmpty || line.startsWith('List of devices')) continue;

        // Format: <serial> device [product:<p> model:<m> device:<d> transport_id:<t>]
        // or      <serial> offline ...
        final parts = line.split(RegExp(r'\s+'));
        if (parts.length < 2) continue;
        final serial = parts[0];
        final state = parts[1];
        if (state != 'device') continue;

        var name = serial;
        var isEmulator = false;
        for (final part in parts.skip(2)) {
          if (part.startsWith('model:')) {
            name = part.substring('model:'.length).replaceAll('_', ' ');
          }
          if (part.startsWith('device:')) {
            final value = part.substring('device:'.length);
            isEmulator = value.toLowerCase().startsWith('generic') ||
                value.toLowerCase().contains('emulator');
          }
        }

        devices.add(
          DeviceInfo(
            id: serial,
            name: name,
            platform: 'Android',
            isEmulator: isEmulator,
          ),
        );
      }
    } on Exception {
      // adb not available or failed.
    }
    return devices;
  }

  static Future<List<DeviceInfo>> _discoverIosDevices() async {
    if (!Platform.isMacOS) return [];
    return IosDeviceDiscovery().discover();
  }
}
