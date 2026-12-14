import 'package:riverpod/riverpod.dart';

import '../models/diagnostic_item.dart';
import '../services/environment_doctor_service.dart';

/// Provider for environment diagnostic reports.
final environmentDoctorProvider =
    StateNotifierProvider<EnvironmentDoctorNotifier, AsyncValue<DiagnosticReport>>((ref) {
  return EnvironmentDoctorNotifier();
});

class EnvironmentDoctorNotifier
    extends StateNotifier<AsyncValue<DiagnosticReport>> {
  EnvironmentDoctorNotifier() : super(const AsyncData(DiagnosticReport(items: [])));

  Future<void> runDiagnosis() async {
    state = const AsyncLoading();
    try {
      final report = await const EnvironmentDoctorService().diagnose();
      state = AsyncData(report);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}
