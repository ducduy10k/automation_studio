import '../../core/errors/failure.dart';
import '../../core/interfaces/automation_engine.dart';
import '../../core/interfaces/execution_context.dart';
import '../../protocols/appium/appium_client.dart';

/// Mobile automation engine using Appium.
class MobileAutomationEngine implements AutomationEngine {
  MobileAutomationEngine();

  AppiumClient? _client;
  ExecutionContext? _context;

  @override
  String get id => 'mobile';

  @override
  String get name => 'Mobile Automation Engine';

  @override
  List<String> get supportedPlatforms => const ['android', 'ios'];

  @override
  Future<void> initialize(ExecutionContext context) async {
    _context = context;
  }

  String _resolvePlatform(Map<String, Object?> parameters) {
    final explicit = parameters['platform'] as String?;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final fromContext = _context?.getVariable('platform') as String?;
    return fromContext ?? 'android';
  }

  /// Starts a session on the given Appium server.
  Future<void> startSession(
    String appiumUrl, {
    required String platformName,
    String? deviceName,
    String? appPath,
    String? bundleId,
  }) async {
    _client = AppiumClient(baseUrl: appiumUrl);

    final isAndroid = platformName.toLowerCase() == 'android';
    final capabilities = <String, dynamic>{
      'platformName': platformName,
      'automationName': isAndroid ? 'UiAutomator2' : 'XCUITest',
      if (deviceName != null) 'deviceName': deviceName,
      if (appPath != null) 'app': appPath,
      if (bundleId != null) isAndroid ? 'appPackage' : 'bundleId': bundleId,
    };

    await _client!.createSession(capabilities);
  }

  @override
  Future<Object?> execute(String keywordId, Map<String, Object?> parameters) async {
    if (_client == null) {
      throw const AutomationFailure(
        message: 'Mobile session not started',
        code: 'MOBILE_SESSION_NOT_STARTED',
      );
    }

    switch (keywordId) {
      case 'mobile.startApplication':
        final platform = _resolvePlatform(parameters);
        final appPath = parameters['appPath'] as String?;
        final capabilities = parameters['capabilities'] as Map<String, dynamic>?;
        await startSession(
          'http://localhost:4723',
          platformName: platform,
          appPath: appPath,
        );
        return null;
      case 'mobile.startExistingApplication':
        final platform = _resolvePlatform(parameters);
        final bundleId = parameters['bundleId'] as String? ?? '';
        final capabilities = parameters['capabilities'] as Map<String, dynamic>?;
        await startSession(
          'http://localhost:4723',
          platformName: platform,
          bundleId: bundleId,
        );
        return null;
      case 'mobile.closeApplication':
      case 'mobile.closeSession':
        await dispose();
        return null;
      case 'mobile.tap':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) {
          throw Exception('Element not found: $locator');
        }
        await _client!.click(elementId);
        return null;
      case 'mobile.doubleTap':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) {
          throw Exception('Element not found: $locator');
        }
        await _client!.doubleTap(elementId);
        return null;
      case 'mobile.longPress':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final duration = (parameters['duration'] as num?)?.toInt() ?? 2000;
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) {
          throw Exception('Element not found: $locator');
        }
        await _client!.longPress(elementId, duration);
        return null;
      case 'mobile.dragAndDrop':
        final locator = parameters['locator'] as String? ?? '';
        final destinationId = parameters['destinationObjectId'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final sourceElementId = await _client!.findElement(strategy, locator);
        if (sourceElementId == null) {
          throw Exception('Source element not found: $locator');
        }
        final targetElementId = await _client!.findElement(strategy, destinationId);
        if (targetElementId == null) {
          throw Exception('Target element not found: $destinationId');
        }
        await _client!.dragAndDrop(sourceElementId, targetElementId);
        return null;
      case 'mobile.swipeWithDuration':
        final startX = parameters['startX'] as num? ?? 0;
        final startY = parameters['startY'] as num? ?? 0;
        final endX = parameters['endX'] as num? ?? 0;
        final endY = parameters['endY'] as num? ?? 0;
        final duration = (parameters['duration'] as num?)?.toInt() ?? 500;
        await _client!.swipeWithDuration(
          startX.toInt(),
          startY.toInt(),
          endX.toInt(),
          endY.toInt(),
          duration,
        );
        return null;
      case 'mobile.getDeviceWidth':
        return await _client!.getDeviceWidth();
      case 'mobile.getDeviceHeight':
        return await _client!.getDeviceHeight();
      case 'mobile.getDeviceOrientation':
        return await _client!.getOrientation();
      case 'mobile.setDeviceOrientation':
        final orientation = parameters['orientation'] as String? ?? 'PORTRAIT';
        await _client!.setOrientation(orientation);
        return null;
      case 'mobile.switchToWebView':
        final context = parameters['context'] as String?;
        await _client!.switchToWebView(context);
        return null;
      case 'mobile.switchToNativeApp':
        await _client!.switchToNativeApp();
        return null;
      case 'mobile.getCurrentContext':
        return await _client!.getCurrentContext();
      case 'mobile.pressBack':
        await _client!.pressBack();
        return null;
      case 'mobile.openNotifications':
        await _client!.openNotifications();
        return null;
      case 'mobile.executeMobileCommand':
        final command = parameters['command'] as String? ?? '';
        final arguments = parameters['arguments'] as Map<String, dynamic>? ?? const {};
        return await _client!.executeMobileCommand(command, arguments);
      case 'mobile.setText':
        final locator = parameters['locator'] as String? ?? '';
        final text = parameters['text'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) {
          throw Exception('Element not found: $locator');
        }
        await _client!.setText(elementId, text);
        return null;
      case 'mobile.clearText':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) {
          throw Exception('Element not found: $locator');
        }
        await _client!.clearText(elementId);
        return null;
      case 'mobile.sendKeys':
        final locator = parameters['locator'] as String? ?? '';
        final text = parameters['text'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) {
          throw Exception('Element not found: $locator');
        }
        await _client!.sendKeys(elementId, text);
        return null;
      case 'mobile.hideKeyboard':
        await _client!.hideKeyboard();
        return null;
      case 'mobile.getText':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) {
          throw Exception('Element not found: $locator');
        }
        return await _client!.getText(elementId);
      case 'mobile.verifyElementExist':
      case 'mobile.verifyElementPresent':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        return elementId != null;
      case 'mobile.verifyElementNotExist':
      case 'mobile.verifyElementNotPresent':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        return elementId == null;
      case 'mobile.verifyElementVisible':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) return false;
        return await _client!.isDisplayed(elementId);
      case 'mobile.verifyElementNotVisible':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) return true;
        return !(await _client!.isDisplayed(elementId));
      case 'mobile.verifyElementText':
        final locator = parameters['locator'] as String? ?? '';
        final expected = parameters['text'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) return false;
        final actual = await _client!.getText(elementId);
        return actual == expected;
      case 'mobile.verifyElementChecked':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) return false;
        return await _client!.isSelected(elementId);
      case 'mobile.verifyElementNotChecked':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) return true;
        return !(await _client!.isSelected(elementId));
      case 'mobile.verifyElementHasAttribute':
      case 'mobile.verifyElementNotHasAttribute':
      case 'mobile.verifyElementAttributeValue':
      case 'mobile.waitForElementHasAttribute':
      case 'mobile.waitForElementNotHasAttribute':
      case 'mobile.waitForElementAttributeValue':
        final locator = parameters['locator'] as String? ?? '';
        final attribute = parameters['attribute'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final elementId = await _client!.findElement(strategy, locator);
        if (elementId == null) {
          return keywordId.startsWith('verifyElementNot') ||
              keywordId.startsWith('waitForElementNot');
        }
        final attrs = await _client!.getAttribute(elementId, attribute);
        final hasAttr = attrs != null;
        if (keywordId.contains('AttributeValue')) {
          final expected = parameters['value'] as String? ?? '';
          return attrs == expected;
        }
        if (keywordId.startsWith('verifyElementNot') ||
            keywordId.startsWith('waitForElementNot')) {
          return !hasAttr;
        }
        return hasAttr;
      case 'mobile.waitForElementPresent':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final timeout = (parameters['timeout'] as num?)?.toInt() ?? 10;
        final end = DateTime.now().add(Duration(seconds: timeout));
        while (DateTime.now().isBefore(end)) {
          final elementId = await _client!.findElement(strategy, locator);
          if (elementId != null) return true;
          await Future.delayed(const Duration(milliseconds: 500));
        }
        return false;
      case 'mobile.waitForElementNotPresent':
        final locator = parameters['locator'] as String? ?? '';
        final strategy = parameters['strategy'] as String? ?? 'accessibility id';
        final timeout = (parameters['timeout'] as num?)?.toInt() ?? 10;
        final end = DateTime.now().add(Duration(seconds: timeout));
        while (DateTime.now().isBefore(end)) {
          final elementId = await _client!.findElement(strategy, locator);
          if (elementId == null) return true;
          await Future.delayed(const Duration(milliseconds: 500));
        }
        return false;
      case 'mobile.delay':
        final seconds = (parameters['seconds'] as num?)?.toInt() ?? 1;
        await Future.delayed(Duration(seconds: seconds));
        return null;
      case 'mobile.scrollToText':
        final text = parameters['text'] as String? ?? '';
        // Best-effort scroll using generic search; real implementation depends on platform.
        await _client!.findElement('xpath', "//*[contains(@text, '$text') or contains(@label, '$text')]");
        return null;
      case 'mobile.swipe':
        final startX = parameters['startX'] as num? ?? 0;
        final startY = parameters['startY'] as num? ?? 0;
        final endX = parameters['endX'] as num? ?? 0;
        final endY = parameters['endY'] as num? ?? 0;
        await _client!.swipe(startX.toInt(), startY.toInt(), endX.toInt(), endY.toInt());
        return null;
      case 'mobile.takeScreenshot':
        return await _client!.takeScreenshot();
      default:
        throw AutomationFailure(
          message: 'Unknown mobile keyword: $keywordId',
          code: 'UNKNOWN_KEYWORD',
        );
    }
  }

  /// Exposes the underlying Appium client for advanced usage.
  AppiumClient? get client => _client;

  @override
  Future<void> dispose() async {
    await _client?.deleteSession();
    _client = null;
  }

  @override
  Future<EngineCheckResult> checkEnvironment() async {
    return const EngineCheckResult(
      ready: false,
      items: [
        EngineCheckItem(
          name: 'Appium Server',
          ready: false,
          message: 'Appium server connection not verified',
          remediation: 'Install Appium and start the server',
        ),
      ],
    );
  }
}
