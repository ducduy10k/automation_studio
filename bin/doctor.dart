import 'dart:io';

import '../lib/features/environment_doctor/models/diagnostic_item.dart';
import '../lib/features/environment_doctor/services/environment_doctor_cli_service.dart';

Future<void> main(List<String> args) async {
  final report = await const EnvironmentDoctorCliService().diagnose();

  for (final item in report.items) {
    final isReady = item.status == DiagnosticStatus.ready;
    final status = isReady ? '✓' : '✗';
    print('$status ${item.name}: ${item.status.name}');
    if (item.message != null) {
      print('  ${item.message}');
    }
    if (item.version != null) {
      print('  Version/Path: ${item.version}');
    }
    if (item.remediation != null) {
      print('  → ${item.remediation}');
    }
  }

  exit(report.isReady ? 0 : 2);
}
