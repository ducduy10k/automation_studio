import 'dart:convert';
import 'dart:io';

import 'package:automation_studio/core/events/event_bus.dart';
import 'package:automation_studio/core/interfaces/test_case.dart';
import 'package:automation_studio/features/devices/models/device_info.dart';
import 'package:automation_studio/runtime/runner/groovy_test_runner.dart';
import 'package:test/test.dart';

void main() {
  test('passes the selected device to the process without profile variables',
      () async {
    final dir = await Directory.systemTemp.createTemp('device_transport_');
    final bus = EventBus();
    addTearDown(() async {
      await bus.dispose();
      await dir.delete(recursive: true);
    });
    final executable = File('${dir.path}/fake-java');
    await executable.writeAsString(r'''#!/bin/sh
capture_dir="$(dirname "$0")"
while [ "$#" -gt 0 ]; do
  case "$1" in
    --device) shift; cp "$1" "$capture_dir/device-captured.json" ;;
    --variables) shift; cp "$1" "$capture_dir/variables-captured.json" ;;
  esac
  shift
done
printf '%s\n' '{"type":"result","success":true,"durationMs":1}'
''');
    await Process.run('chmod', ['+x', executable.path]);
    final runner = GroovyTestRunner(
      eventBus: bus,
      javaPath: executable.path,
      runnerJarPath: '/unused/runner.jar',
    );
    const device = DeviceInfo(
      id: 'chosen-udid',
      name: 'Chosen iPhone',
      platform: 'iOS',
      version: '18.0',
    );
    final result = await runner.runTestCase(
      const TestCase(
        id: 'device-test',
        name: 'Device Test',
        scriptLanguage: ScriptLanguage.groovy,
        scriptSource: "Mobile.startExistingApplication('com.example.app')",
      ),
      variables: const {},
      selectedDevice: device,
    );
    expect(result.success, isTrue);
    expect(jsonDecode(await File('${dir.path}/device-captured.json').readAsString()), {
      'platformName': 'iOS',
      'deviceName': 'Chosen iPhone',
      'udid': 'chosen-udid',
      'platformVersion': '18.0',
    });
    expect(jsonDecode(await File('${dir.path}/variables-captured.json').readAsString()), isEmpty);
  }, skip: Platform.isWindows ? 'Uses a POSIX process fixture' : false);
}
