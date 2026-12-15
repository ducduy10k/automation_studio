import 'dart:convert';

import 'package:automation_studio/features/devices/services/ios_device_discovery.dart';
import 'package:test/test.dart';

Map<String, Object?> physical({
  String id = '00008140-001648480C8A801C',
  bool available = true,
  bool simulator = false,
  String platform = 'com.apple.platform.iphoneos',
}) =>
    {
      'identifier': id,
      'name': 'My iPhone',
      'simulator': simulator,
      'available': available,
      'platform': platform,
      'operatingSystemVersion': '27.2.1 (24B156)',
    };

Map<String, Object?> simulators() => {
      'devices': {
        'com.apple.CoreSimulator.SimRuntime.iOS-18-0': [
          {
            'udid': 'sim-1',
            'name': 'iPhone Simulator',
            'state': 'Booted',
            'isAvailable': true,
          },
          {'udid': 'sim-off', 'name': 'Off', 'state': 'Shutdown'},
          {
            'udid': 'sim-broken',
            'name': 'Broken',
            'state': 'Booted',
            'isAvailable': false,
          },
        ],
        'com.apple.CoreSimulator.SimRuntime.tvOS-18-0': [
          {'udid': 'tv', 'name': 'Apple TV', 'state': 'Booted'},
        ],
      },
    };

void main() {
  test('lists real iPhones and booted iOS simulators with Appium versions',
      () async {
    final discovery = IosDeviceDiscovery(
      runCommand: (args) async {
        if (args.first == 'xcdevice') {
          return jsonEncode([
            physical(),
            physical(), // Duplicate records must not duplicate picker entries.
            physical(id: 'offline', available: false),
            physical(id: 'simulator', simulator: true),
            physical(id: 'mac', platform: 'com.apple.platform.macosx'),
            {
              ...physical(id: 'error'),
              'error': {'description': 'Not ready'},
            },
            {'identifier': 'malformed'},
          ]);
        }
        return jsonEncode(simulators());
      },
    );
    final devices = await discovery.discover();
    expect(devices, hasLength(2));
    expect(devices.first.id, '00008140-001648480C8A801C');
    expect(devices.first.isEmulator, isFalse);
    expect(devices.first.toSessionJson(), {
      'platformName': 'iOS',
      'deviceName': 'My iPhone',
      'udid': '00008140-001648480C8A801C',
      'platformVersion': '27.2.1',
    });
    expect(devices.last.id, 'sim-1');
    expect(devices.last.isEmulator, isTrue);
    expect(devices.last.version, '18.0');
  });

  test('simulator failure does not hide a physical iPhone', () async {
    final discovery = IosDeviceDiscovery(
      runCommand: (args) async {
        if (args.first == 'simctl') {
          throw const FormatException('CoreSimulator unavailable');
        }
        return jsonEncode([physical()]);
      },
    );
    final devices = await discovery.discover();
    expect(devices, hasLength(1));
    expect(devices.single.isEmulator, isFalse);
  });

  test('xcdevice command failure does not hide a booted simulator', () async {
    final discovery = IosDeviceDiscovery(
      runCommand: (args) async =>
          args.first == 'xcdevice' ? null : jsonEncode(simulators()),
    );
    final devices = await discovery.discover();
    expect(devices.single.id, 'sim-1');
  });

  test('malformed Xcode JSON does not hide a booted simulator', () async {
    final discovery = IosDeviceDiscovery(
      runCommand: (args) async =>
          args.first == 'xcdevice' ? 'invalid JSON' : jsonEncode(simulators()),
    );
    expect((await discovery.discover()).single.id, 'sim-1');
  });
}
