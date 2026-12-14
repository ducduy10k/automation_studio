import 'package:automation_studio/features/test_suites/models/test_suite.dart';
import 'package:automation_studio/runtime/generators/suite_code_generator.dart';
import 'package:test/test.dart';

void main() {
  const generator = SuiteCodeGenerator();

  group('SuiteCodeGenerator', () {
    test('generates a master script that evaluates test case scripts', () {
      final suite = TestSuite.create(
        name: 'Smoke Suite',
        description: 'Critical path tests',
        testCaseIds: ['tc1', 'tc2'],
      );

      final source = generator.generate(
        suite,
        testCasePaths: ['Login/LoginTest.groovy', 'Checkout/OrderTest.groovy'],
      );

      expect(source, contains('// Test suite: Smoke Suite'));
      expect(source, contains('log.info("Starting suite: Smoke Suite")'));
      expect(source, contains("evaluate(new File(__suiteDir, '../Login/LoginTest.groovy'))"));
      expect(source, contains("evaluate(new File(__suiteDir, '../Checkout/OrderTest.groovy'))"));
      expect(source, contains('log.success("Finished suite: Smoke Suite")'));
    });
  });
}
