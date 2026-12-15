import 'dart:convert';

import '../../../core/process/process_manager.dart';
import '../models/device_info.dart';

typedef XcrunDeviceCommand = Future<String?> Function(List<String> arguments);

/// Combines physical iOS devices from Xcode with booted iOS simulators.
class IosDeviceDiscovery {
  IosDeviceDiscovery({XcrunDeviceCommand? runCommand})
      : _runCommand = runCommand ?? _runXcrun;

  final XcrunDeviceCommand _runCommand;

  static Future<String?> _runXcrun(List<String> arguments) async {
    final result = await ProcessManager.run(
      'xcrun',
      arguments,
      timeout: const Duration(seconds: 15),
    );
    return result.exitCode == 0 ? result.stdout : null;
  }

  Future<List<DeviceInfo>> discover() async {
    // A missing/broken simulator service must not hide a connected iPhone.
    final results = await Future.wait([
      _readDevices(['xcdevice', 'list', '--timeout=5'], _physicalDevices),
      _readDevices(['simctl', 'list', 'devices', 'booted', '-j'], _simulators),
    ]);
    final byId = <String, DeviceInfo>{};
    for (final devices in results) {
      for (final device in devices) {
        byId.putIfAbsent(device.id.toLowerCase(), () => device);
      }
    }
    return byId.values.toList();
  }

  Future<List<DeviceInfo>> _readDevices(
    List<String> arguments,
    List<DeviceInfo> Function(Object? json) parse,
  ) async {
    try {
      final output = await _runCommand(arguments);
      return output == null ? [] : parse(jsonDecode(output));
    } on Exception {
      return [];
    }
  }

  static List<DeviceInfo> _physicalDevices(Object? json) {
    if (json is! List<dynamic>) return [];
    final devices = <DeviceInfo>[];
    for (final item in json) {
      if (item is! Map<String, dynamic> ||
          item['simulator'] != false ||
          item['platform'] != 'com.apple.platform.iphoneos' ||
          item['available'] != true ||
          item['error'] != null) {
        continue;
      }
      final id = item['identifier'];
      final name = item['name'];
      if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
        continue;
      }
      devices.add(
        DeviceInfo(
          id: id,
          name: name,
          platform: 'iOS',
          version: _version(item['operatingSystemVersion']),
        ),
      );
    }
    return devices;
  }

  static List<DeviceInfo> _simulators(Object? json) {
    if (json is! Map<String, dynamic>) return [];
    final runtimes = json['devices'];
    if (runtimes is! Map<String, dynamic>) return [];
    final devices = <DeviceInfo>[];
    for (final runtime in runtimes.entries) {
      final version = RegExp(r'\.iOS-(\d+(?:-\d+)*)$')
          .firstMatch(runtime.key)
          ?.group(1)
          ?.replaceAll('-', '.');
      if (version == null || runtime.value is! List<dynamic>) continue;
      for (final item in runtime.value as List<dynamic>) {
        if (item is! Map<String, dynamic> ||
            item['state'] != 'Booted' ||
            item['isAvailable'] == false) {
          continue;
        }
        final id = item['udid'];
        final name = item['name'];
        if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
          continue;
        }
        devices.add(
          DeviceInfo(
            id: id,
            name: name,
            platform: 'iOS',
            version: version,
            isEmulator: true,
          ),
        );
      }
    }
    return devices;
  }

  static String? _version(Object? value) => value is String
      ? RegExp(r'^\d+(?:\.\d+)*').firstMatch(value)?.group(0)
      : null;
}
