import 'package:automation_studio/core/errors/failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Failure', () {
    test('should hold message and code', () {
      const failure = ValidationFailure(
        message: 'Invalid input',
        code: 'INVALID_INPUT',
      );

      expect(failure.message, 'Invalid input');
      expect(failure.code, 'INVALID_INPUT');
    });

    test('AutomationFailure can hold screenshot path', () {
      const failure = AutomationFailure(
        message: 'Element not found',
        screenshotPath: '/tmp/screenshot.png',
      );

      expect(failure.screenshotPath, '/tmp/screenshot.png');
    });
  });
}
