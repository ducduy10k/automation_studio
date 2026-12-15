import 'package:automation_studio/core/interfaces/test_case.dart';
import 'package:automation_studio/core/interfaces/test_step.dart';
import 'package:automation_studio/features/object_repository/models/test_object.dart';
import 'package:automation_studio/runtime/generators/groovy_code_generator.dart';
import 'package:test/test.dart';

void main() {
  const generator = GroovyCodeGenerator();

  group('GroovyCodeGenerator', () {
    test('generates real Groovy calls for web keywords', () {
      final testCase = TestCase.create(
        name: 'Login Test',
        description: 'Logs into the application',
        steps: [
          TestStep(
            id: 's1',
            keywordId: 'web.openBrowser',
            parameters: {'url': 'https://example.com', 'headless': true},
          ),
          TestStep(
            id: 's2',
            keywordId: 'web.navigateToUrl',
            parameters: {'url': 'https://example.com/login'},
          ),
          TestStep(
            id: 's3',
            keywordId: 'web.setText',
            objectId: 'username',
            parameters: {'text': '\${username}'},
          ),
          TestStep(
            id: 's4',
            keywordId: 'web.click',
            objectId: 'loginBtn',
            failureHandling: FailureHandling.stopOnFailure,
          ),
          TestStep(
            id: 's5',
            keywordId: 'web.takeScreenshot',
            outputVariable: 'screenshot',
          ),
          TestStep(
            id: 's6',
            keywordId: 'web.closeBrowser',
          ),
        ],
      );

      final source = generator.generate(
        testCase,
        objectRepository: {
          'username': TestObject(
            id: 'username',
            name: 'username',
            type: TestObjectType.web,
            folderPath: 'Login',
          ),
          'loginBtn': TestObject(
            id: 'loginBtn',
            name: 'btn_login',
            type: TestObjectType.web,
            folderPath: 'Login',
          ),
        },
      );

      expect(source, contains("import com.automationstudio.groovy.model.FailureHandling"));
      expect(source, contains("import com.automationstudio.groovy.webui.WebUI"));
      expect(source, contains("import static com.automationstudio.groovy.ObjectRepository.findTestObject"));

      expect(source, contains("WebUI.openBrowser('https://example.com', true)"));
      expect(source, contains("WebUI.navigateToUrl('https://example.com/login')"));
      expect(
        source,
        contains("WebUI.setText(findTestObject('Login/username'), vars.username)"),
      );
      expect(
        source,
        contains("WebUI.click(findTestObject('Login/btn_login'))"),
      );
      expect(source, contains("def screenshot = WebUI.takeScreenshot()"));
      expect(source, contains('WebUI.closeBrowser()'));
    });

    test('includes failure handling when not stopOnFailure', () {
      final testCase = TestCase.create(
        name: 'Optional Click',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'web.click',
            objectId: 'maybe',
            failureHandling: FailureHandling.optional,
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(
        source,
        contains("WebUI.click(findTestObject('maybe'), FailureHandling.OPTIONAL)"),
      );
    });

    test('generates mobile calls', () {
      final testCase = TestCase.create(
        name: 'Mobile Flow',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'mobile.startApplication',
            parameters: {'platform': 'android', 'appPath': '/app.apk'},
          ),
          TestStep(
            id: 's1b',
            keywordId: 'mobile.startExistingApplication',
            parameters: {'platform': 'android', 'bundleId': 'com.example.app'},
          ),
          TestStep(
            id: 's2',
            keywordId: 'mobile.tap',
            objectId: 'btn',
            parameters: {'timeout': 15},
          ),
          TestStep(
            id: 's3',
            keywordId: 'mobile.setText',
            objectId: 'input',
            parameters: {'text': 'hello', 'timeout': 10},
          ),
          TestStep(
            id: 's4',
            keywordId: 'mobile.getText',
            objectId: 'label',
            parameters: {'timeout': 10},
            outputVariable: 'value',
          ),
          TestStep(
            id: 's5',
            keywordId: 'mobile.verifyElementExist',
            objectId: 'btn',
            parameters: {'timeout': 5},
          ),
          TestStep(
            id: 's6',
            keywordId: 'mobile.scrollToText',
            parameters: {'text': 'Save'},
          ),
          TestStep(
            id: 's7',
            keywordId: 'mobile.swipe',
            parameters: {'startX': 100, 'startY': 200, 'endX': 100, 'endY': 400},
          ),
          TestStep(
            id: 's8',
            keywordId: 'mobile.closeApplication',
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains("import com.automationstudio.groovy.mobile.Mobile"));
      expect(source, contains("Mobile.startApplication('android', '/app.apk')"));
      expect(source, contains("Mobile.startExistingApplication('android', 'com.example.app')"));
      expect(source, contains("Mobile.tap(findTestObject('btn'), 15)"));
      expect(source, contains("Mobile.setText(findTestObject('input'), 'hello', 10)"));
      expect(source, contains("def value = Mobile.getText(findTestObject('label'), 10)"));
      expect(source, contains("Mobile.verifyElementExist(findTestObject('btn'), 5)"));
      expect(source, contains("Mobile.scrollToText('Save')"));
      expect(source, contains('Mobile.swipe(100, 200, 100, 400)'));
      expect(source, contains('Mobile.closeApplication()'));
    });

    test('falls back to run platform when mobile platform parameter is omitted', () {
      final testCase = TestCase.create(
        name: 'Mobile Run Platform',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'mobile.startApplication',
            parameters: {'appPath': '/app.apk'},
          ),
          TestStep(
            id: 's2',
            keywordId: 'mobile.startExistingApplication',
            parameters: {'bundleId': 'com.example.app'},
          ),
        ],
      );

      final source = generator.generate(testCase, defaultPlatform: 'ios');
      expect(source, contains("Mobile.startApplication('ios', '/app.apk')"));
      expect(
        source,
        contains("Mobile.startExistingApplication('ios', 'com.example.app')"),
      );
    });

    test('falls back to vars.platform when no platform is provided', () {
      final testCase = TestCase.create(
        name: 'Mobile Vars Platform',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'mobile.startApplication',
            parameters: {'appPath': '/app.apk'},
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains('Mobile.startApplication(vars.platform, \'/app.apk\')'));
    });

    test('generates API keywords', () {
      final testCase = TestCase.create(
        name: 'API Test',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'api.sendRequest',
            parameters: {
              'method': 'GET',
              'url': 'https://api.example.com/users',
              'headers': {'Accept': 'application/json'},
              'queryParams': {'page': '1'},
            },
          ),
          TestStep(
            id: 's2',
            keywordId: 'api.verifyStatusCode',
            parameters: {'expectedStatusCode': 200},
          ),
          TestStep(
            id: 's3',
            keywordId: 'api.verifyResponseContains',
            parameters: {'expectedText': 'user'},
          ),
          TestStep(
            id: 's4',
            keywordId: 'api.verifyJsonPath',
            parameters: {'jsonPath': r'$.data[0].id', 'expectedValue': '123'},
          ),
          TestStep(
            id: 's5',
            keywordId: 'api.setVariableFromResponse',
            parameters: {'variableName': 'userId', 'jsonPath': r'$.data[0].id'},
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains('import com.automationstudio.groovy.api.API'));
      expect(
        source,
        contains(
          "API.sendRequest('GET', 'https://api.example.com/users', [Accept: 'application/json'], [page: '1'])",
        ),
      );
      expect(source, contains('API.verifyStatusCode(200)'));
      expect(source, contains("API.verifyResponseContains('user')"));
      expect(source, contains("API.verifyJsonPath('\$.data[0].id', '123')"));
      expect(
        source,
        contains("vars.userId = API.setVariableFromResponse('userId', '\$.data[0].id')"),
      );
    });

    test('generates API send saved request keyword', () {
      final testCase = TestCase.create(
        name: 'API Saved Request Test',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'api.sendSavedRequest',
            parameters: {'requestId': 'req-123'},
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains("API.sendSavedRequest('req-123')"));
    });

    test('generates Group 1 mobile verification and wait keywords', () {
      final testCase = TestCase.create(
        name: 'Mobile Verification',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'mobile.waitForElementPresent',
            objectId: 'btn',
            parameters: {'timeout': 20},
          ),
          TestStep(
            id: 's2',
            keywordId: 'mobile.verifyElementVisible',
            objectId: 'btn',
            parameters: {'timeout': 10},
          ),
          TestStep(
            id: 's3',
            keywordId: 'mobile.verifyElementText',
            objectId: 'label',
            parameters: {'text': 'Welcome', 'timeout': 10},
          ),
          TestStep(
            id: 's4',
            keywordId: 'mobile.verifyElementAttributeValue',
            objectId: 'field',
            parameters: {'attribute': 'enabled', 'value': 'true', 'timeout': 10},
          ),
          TestStep(
            id: 's5',
            keywordId: 'mobile.delay',
            parameters: {'seconds': 3},
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains("Mobile.waitForElementPresent(findTestObject('btn'), 20)"));
      expect(source, contains("Mobile.verifyElementVisible(findTestObject('btn'), 10)"));
      expect(source, contains("Mobile.verifyElementText(findTestObject('label'), 'Welcome', 10)"));
      expect(
        source,
        contains("Mobile.verifyElementAttributeValue(findTestObject('field'), 'enabled', 'true', 10)"),
      );
      expect(source, contains('Mobile.delay(3)'));
    });

    test('generates Group 2 mobile text input keywords', () {
      final testCase = TestCase.create(
        name: 'Mobile Text Input',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'mobile.setText',
            objectId: 'input',
            parameters: {'text': 'hello', 'timeout': 10},
          ),
          TestStep(
            id: 's2',
            keywordId: 'mobile.clearText',
            objectId: 'input',
            parameters: {'timeout': 10},
          ),
          TestStep(
            id: 's3',
            keywordId: 'mobile.sendKeys',
            objectId: 'input',
            parameters: {'text': 'world', 'timeout': 10},
          ),
          TestStep(
            id: 's4',
            keywordId: 'mobile.hideKeyboard',
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains("Mobile.setText(findTestObject('input'), 'hello', 10)"));
      expect(source, contains("Mobile.clearText(findTestObject('input'), 10)"));
      expect(source, contains("Mobile.sendKeys(findTestObject('input'), 'world', 10)"));
      expect(source, contains('Mobile.hideKeyboard()'));
    });

    test('generates Group 3 mobile gesture keywords', () {
      final testCase = TestCase.create(
        name: 'Mobile Gestures',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'mobile.doubleTap',
            objectId: 'btn',
            parameters: {'timeout': 10},
          ),
          TestStep(
            id: 's2',
            keywordId: 'mobile.longPress',
            objectId: 'btn',
            parameters: {'duration': 3000, 'timeout': 10},
          ),
          TestStep(
            id: 's3',
            keywordId: 'mobile.dragAndDrop',
            objectId: 'source',
            parameters: {'destinationObjectId': 'target', 'timeout': 10},
          ),
          TestStep(
            id: 's4',
            keywordId: 'mobile.swipeWithDuration',
            parameters: {'startX': 100, 'startY': 200, 'endX': 100, 'endY': 600, 'duration': 800},
          ),
        ],
      );

      final source = generator.generate(
        testCase,
        objectRepository: {
          'source': TestObject(id: 'source', name: 'source', type: TestObjectType.mobile),
          'target': TestObject(id: 'target', name: 'target', type: TestObjectType.mobile),
        },
      );
      expect(source, contains("Mobile.doubleTap(findTestObject('btn'), 10)"));
      expect(source, contains("Mobile.longPress(findTestObject('btn'), 3000, 10)"));
      expect(
        source,
        contains("Mobile.dragAndDrop(findTestObject('source'), findTestObject('target'), 10)"),
      );
      expect(source, contains('Mobile.swipeWithDuration(100, 200, 100, 600, 800)'));
    });

    test('generates Group 4 mobile device and context keywords', () {
      final testCase = TestCase.create(
        name: 'Mobile Device Context',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'mobile.getDeviceWidth',
            outputVariable: 'width',
          ),
          TestStep(
            id: 's2',
            keywordId: 'mobile.getDeviceHeight',
            outputVariable: 'height',
          ),
          TestStep(
            id: 's3',
            keywordId: 'mobile.getDeviceOrientation',
            outputVariable: 'orientation',
          ),
          TestStep(
            id: 's4',
            keywordId: 'mobile.setDeviceOrientation',
            parameters: {'orientation': 'LANDSCAPE'},
          ),
          TestStep(
            id: 's5',
            keywordId: 'mobile.switchToWebView',
            parameters: {'context': 'WEBVIEW_com.example'},
          ),
          TestStep(
            id: 's6',
            keywordId: 'mobile.switchToNativeApp',
          ),
          TestStep(
            id: 's7',
            keywordId: 'mobile.getCurrentContext',
            outputVariable: 'context',
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains('def width = Mobile.getDeviceWidth()'));
      expect(source, contains('def height = Mobile.getDeviceHeight()'));
      expect(source, contains('def orientation = Mobile.getDeviceOrientation()'));
      expect(source, contains("Mobile.setDeviceOrientation('LANDSCAPE')"));
      expect(source, contains("Mobile.switchToWebView('WEBVIEW_com.example')"));
      expect(source, contains('Mobile.switchToNativeApp()'));
      expect(source, contains('def context = Mobile.getCurrentContext()'));
    });

    test('generates Group 5 mobile utility keywords', () {
      final testCase = TestCase.create(
        name: 'Mobile Utilities',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'mobile.pressBack',
          ),
          TestStep(
            id: 's2',
            keywordId: 'mobile.openNotifications',
          ),
          TestStep(
            id: 's3',
            keywordId: 'mobile.executeMobileCommand',
            parameters: {
              'command': 'shell',
              'arguments': {'command': 'echo hello', 'args': <String>[], 'includeStderr': true},
            },
            outputVariable: 'shellResult',
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains('Mobile.pressBack()'));
      expect(source, contains('Mobile.openNotifications()'));
      expect(
        source,
        contains(
          "def shellResult = Mobile.executeMobileCommand('shell', [command: 'echo hello', args: [], includeStderr: true])",
        ),
      );
    });

    test('generates control flow blocks', () {
      final testCase = TestCase.create(
        name: 'Control Flow',
        steps: [
          TestStep(
            id: 's1',
            keywordId: 'control.if',
            parameters: const {'condition': 'value > 10'},
            children: const [
              TestStep(
                id: 's1a',
                keywordId: 'web.click',
                objectId: 'btn',
              ),
            ],
          ),
          TestStep(
            id: 's2',
            keywordId: 'control.else',
            children: const [
              TestStep(
                id: 's2a',
                keywordId: 'web.navigateToUrl',
                parameters: {'url': 'https://example.com'},
              ),
            ],
          ),
          TestStep(
            id: 's3',
            keywordId: 'control.switch',
            parameters: const {'expression': 'status'},
            children: const [
              TestStep(
                id: 's3a',
                keywordId: 'control.case',
                parameters: {'value': "'active'"},
                children: [
                  TestStep(
                    id: 's3a1',
                    keywordId: 'web.click',
                    objectId: 'activateBtn',
                  ),
                ],
              ),
              TestStep(
                id: 's3b',
                keywordId: 'control.default',
                children: [
                  TestStep(
                    id: 's3b1',
                    keywordId: 'web.back',
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains('if (value > 10) {'));
      expect(source, contains('  WebUI.click(findTestObject(\'btn\'))'));
      expect(source, contains('} else {'));
      expect(source, contains("  WebUI.navigateToUrl('https://example.com')"));
      expect(source, contains('switch (status) {'));
      expect(source, contains("case 'active': {"));
      expect(source, contains('    break'));
      expect(source, contains('default: {'));
    });

    test('skips disabled steps', () {
      final testCase = TestCase.create(
        name: 'Skip Test',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'web.openBrowser',
            enabled: false,
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains('// skipped disabled step: web.openBrowser'));
      expect(source, isNot(contains('WebUI.openBrowser')));
    });

    test('generates API keywords', () {
      final testCase = TestCase.create(
        name: 'API Test',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'api.sendRequest',
            parameters: {
              'method': 'GET',
              'url': 'https://api.example.com/users',
              'headers': {'Accept': 'application/json'},
            },
          ),
          TestStep(
            id: 's2',
            keywordId: 'api.verifyStatusCode',
            parameters: {'expectedStatusCode': 200},
          ),
          TestStep(
            id: 's3',
            keywordId: 'api.verifyResponseContains',
            parameters: {'expectedText': 'user'},
          ),
          TestStep(
            id: 's4',
            keywordId: 'api.verifyJsonPath',
            parameters: {'jsonPath': r'$.data[0].id', 'expectedValue': '123'},
          ),
          TestStep(
            id: 's5',
            keywordId: 'api.setVariableFromResponse',
            parameters: {'variableName': 'userId', 'jsonPath': r'$.data[0].id'},
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(source, contains("import com.automationstudio.groovy.api.API"));
      expect(
        source,
        contains("API.sendRequest('GET', 'https://api.example.com/users', [Accept: 'application/json'])"),
      );
      expect(source, contains('API.verifyStatusCode(200)'));
      expect(source, contains("API.verifyResponseContains('user')"));
      expect(source, contains("API.verifyJsonPath('\$.data[0].id', '123')"));
      expect(
        source,
        contains("vars.userId = API.setVariableFromResponse('userId', '\$.data[0].id')"),
      );
    });

    test('parses string-encoded capabilities into Groovy map literals', () {
      final testCase = TestCase.create(
        name: 'Mobile String Capabilities',
        steps: const [
          TestStep(
            id: 's1',
            keywordId: 'mobile.startApplication',
            parameters: {
              'platform': 'Android',
              'appPath': 'com.example.app',
              'capabilities': r'{deviceName: ${deviceName}}',
            },
          ),
          TestStep(
            id: 's2',
            keywordId: 'mobile.startApplication',
            parameters: {
              'platform': 'android',
              'appPath': 'com.example.app',
              'capabilities': '{"deviceName": "Pixel 6", "noReset": true}',
            },
          ),
          TestStep(
            id: 's3',
            keywordId: 'mobile.startExistingApplication',
            parameters: {
              'platform': 'android',
              'bundleId': 'com.example.app',
              'capabilities': <String, Object?>{},
            },
          ),
        ],
      );

      final source = generator.generate(testCase);
      expect(
        source,
        contains("Mobile.startApplication('Android', 'com.example.app', [deviceName: vars.deviceName])"),
      );
      expect(
        source,
        contains("Mobile.startApplication('android', 'com.example.app', [deviceName: 'Pixel 6', noReset: true])"),
      );
      expect(
        source,
        contains("Mobile.startExistingApplication('android', 'com.example.app', [:])"),
      );
    });
  });
}
