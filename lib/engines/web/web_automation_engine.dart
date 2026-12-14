import '../../core/errors/failure.dart';
import '../../core/interfaces/automation_engine.dart';
import '../../core/interfaces/execution_context.dart';
import '../../features/object_repository/models/test_object.dart';
import '../../features/web_drivers/services/chrome_for_testing_service.dart';
import '../../protocols/cdp/cdp_client.dart';
import 'actionability_engine.dart';
import 'browser_manager.dart';
import 'locator_engine.dart';
import 'web_keywords.dart';

/// Web automation engine implementation using Chrome DevTools Protocol.
class WebAutomationEngine implements AutomationEngine {
  WebAutomationEngine();

  CdpClient? _client;
  LocatorEngine? _locatorEngine;
  ActionabilityEngine? _actionabilityEngine;
  ExecutionContext? _context;

  @override
  String get id => 'web';

  @override
  String get name => 'Web Automation Engine';

  @override
  List<String> get supportedPlatforms => const ['web'];

  @override
  Future<void> initialize(ExecutionContext context) async {
    _context = context;
  }

  /// Attaches to a running browser using the given CDP WebSocket URL.
  Future<void> attachToBrowser(String wsUrl) async {
    _client = CdpClient();
    await _client!.connect(wsUrl);

    // Enable the CDP domains we need before issuing commands.
    await _enableRequiredDomains();

    _locatorEngine = LocatorEngine(_client!);
    _actionabilityEngine = ActionabilityEngine(_client!);
  }

  Future<void> _enableRequiredDomains() async {
    if (_client == null) return;
    try {
      await _client!.send('Runtime.enable');
      await _client!.send('Page.enable');
      await _client!.send('DOM.enable');
      await _client!.send('Network.enable');
      await _client!.send('Overlay.enable');
    } on Exception catch (e) {
      throw AutomationFailure(
        message: 'Failed to enable CDP domains: $e',
        code: 'CDP_ENABLE_FAILED',
      );
    }
  }

  /// Launches a new browser instance and attaches to it.
  ///
  /// If no browser is installed, falls back to a managed Chrome for Testing
  /// bundle downloaded via [ChromeForTestingService].
  Future<void> launchBrowser({
    String? executable,
    bool headless = false,
    String? initialUrl,
  }) async {
    String? resolvedExecutable = executable;
    if (resolvedExecutable == null) {
      final browsers = BrowserManager.discoverBrowsers();
      if (browsers.isNotEmpty) {
        resolvedExecutable = browsers.first.executable;
      } else {
        final managed = await ChromeForTestingService().getInstalled();
        if (managed != null) {
          resolvedExecutable = managed.chromeExecutable;
        }
      }
    }

    if (resolvedExecutable == null) {
      throw const AutomationFailure(
        message:
            'No Chromium-based browser found. Install Chrome or use "Update WebDrivers" to download one automatically.',
        code: 'BROWSER_NOT_FOUND',
      );
    }

    final wsUrl = await BrowserManager.launch(
      executable: resolvedExecutable,
      headless: headless,
      initialUrl: initialUrl,
    );
    await attachToBrowser(wsUrl);
  }

  @override
  Future<Object?> execute(
    String keywordId,
    Map<String, Object?> parameters,
  ) async {
    if (_client == null) {
      throw const AutomationFailure(
        message: 'Browser not attached',
        code: 'BROWSER_NOT_ATTACHED',
      );
    }

    final keyword = webKeywords[keywordId];
    if (keyword == null) {
      throw AutomationFailure(
        message: 'Unknown web keyword: $keywordId',
        code: 'UNKNOWN_KEYWORD',
      );
    }

    return keyword.execute(_context!, parameters);
  }

  @override
  Future<void> dispose() async {
    await _client?.disconnect();
    _client = null;
    _locatorEngine = null;
    _actionabilityEngine = null;
  }

  @override
  Future<EngineCheckResult> checkEnvironment() async {
    final browsers = BrowserManager.discoverBrowsers();
    final managed = await ChromeForTestingService().getInstalled();
    final ready = browsers.isNotEmpty || managed != null;

    String message;
    String? remediation;
    if (managed != null) {
      message = 'Managed Chrome for Testing ${managed.version}';
    } else if (browsers.isNotEmpty) {
      message = 'Found ${browsers.first.name}';
    } else {
      message = 'No Chromium-based browser found';
      remediation =
          'Use "Update WebDrivers" to download Chrome for Testing automatically, or install Google Chrome/Chromium/Edge';
    }

    return EngineCheckResult(
      ready: ready,
      items: [
        EngineCheckItem(
          name: 'Chromium Browser',
          ready: ready,
          message: message,
          remediation: remediation,
        ),
      ],
    );
  }

  /// Exposes the underlying CDP client for advanced usage.
  CdpClient? get client => _client;

  /// Exposes the locator engine.
  LocatorEngine? get locatorEngine => _locatorEngine;

  /// Exposes the actionability engine.
  ActionabilityEngine? get actionabilityEngine => _actionabilityEngine;

  /// Validates the object's locators against the currently loaded page.
  ///
  /// Returns the result for the first locator that matches at least one
  /// element. If no locator matches, the primary locator result is returned
  /// with [LocatorValidationResult.matchCount] set to 0.
  Future<LocatorValidationResult> validateObject(TestObject object) async {
    if (_locatorEngine == null) {
      throw const AutomationFailure(
        message: 'Browser not attached',
        code: 'BROWSER_NOT_ATTACHED',
      );
    }

    final sorted = List<LocatorEntry>.from(object.locators)
      ..sort((a, b) => b.priority.compareTo(a.priority));

    LocatorValidationResult? primaryResult;
    for (var i = 0; i < sorted.length; i++) {
      final entry = sorted[i];
      final locator = _parseLocatorEntry(entry);
      final ids = await _locatorEngine!.findElements(locator);
      final result = LocatorValidationResult(
        locator: locator,
        matchCount: ids.length,
        nodeId: ids.isEmpty ? null : ids.first,
      );
      if (i == 0) primaryResult = result;
      if (result.found) return result;
    }

    return primaryResult ??
        const LocatorValidationResult(
          locator: Locator(strategy: LocatorStrategy.cssSelector, value: ''),
          matchCount: 0,
        );
  }

  /// Highlights the first element matched by [object] on the current page.
  Future<void> highlightObject(TestObject object) async {
    final result = await validateObject(object);
    if (!result.found || result.nodeId == null) {
      throw AutomationFailure(
        message: 'Cannot highlight: no element found for ${object.name}',
        code: 'HIGHLIGHT_NO_MATCH',
      );
    }
    await _locatorEngine!.highlightElement(result.nodeId!);
  }

  Locator _parseLocatorEntry(LocatorEntry entry) {
    switch (entry.strategy) {
      case 'xpath':
        return Locator(strategy: LocatorStrategy.xpath, value: entry.value);
      case 'id':
        return Locator(strategy: LocatorStrategy.id, value: entry.value);
      case 'name':
        return Locator(strategy: LocatorStrategy.name, value: entry.value);
      case 'tagName':
        return Locator(strategy: LocatorStrategy.tagName, value: entry.value);
      case 'text':
        return Locator(strategy: LocatorStrategy.text, value: entry.value);
      case 'partialText':
        return Locator(
          strategy: LocatorStrategy.partialText,
          value: entry.value,
        );
      case 'ariaRole':
        return Locator(strategy: LocatorStrategy.ariaRole, value: entry.value);
      case 'accessibleName':
        return Locator(
          strategy: LocatorStrategy.accessibleName,
          value: entry.value,
        );
      case 'attribute':
        return Locator(strategy: LocatorStrategy.attribute, value: entry.value);
      case 'cssSelector':
      default:
        return Locator(
          strategy: LocatorStrategy.cssSelector,
          value: entry.value,
        );
    }
  }
}
