import 'package:automation_studio/features/environment_doctor/models/diagnostic_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DiagnosticReport', () {
    test('isReady returns true when all items are ready', () {
      const report = DiagnosticReport(
        items: [
          DiagnosticItem(
            id: 'flutter',
            name: 'Flutter SDK',
            status: DiagnosticStatus.ready,
          ),
          DiagnosticItem(
            id: 'node',
            name: 'Node.js',
            status: DiagnosticStatus.ready,
          ),
        ],
      );

      expect(report.isReady, true);
      expect(report.issues, isEmpty);
    });

    test('isReady returns false when any item is not ready', () {
      const report = DiagnosticReport(
        items: [
          DiagnosticItem(
            id: 'flutter',
            name: 'Flutter SDK',
            status: DiagnosticStatus.ready,
          ),
          DiagnosticItem(
            id: 'android_home',
            name: 'ANDROID_HOME',
            status: DiagnosticStatus.treatmentRequired,
          ),
        ],
      );

      expect(report.isReady, false);
      expect(report.issues.length, 1);
      expect(report.issues.first.id, 'android_home');
    });
  });
}
