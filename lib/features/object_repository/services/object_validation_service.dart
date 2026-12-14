import '../../../core/events/event_bus.dart';
import '../../../core/interfaces/execution_context.dart';
import '../../../engines/web/locator_engine.dart';
import '../../../engines/web/web_automation_engine.dart';
import '../models/test_object.dart';

/// Result of validating an object against a live browser page.
class ObjectValidationResult {
  const ObjectValidationResult({
    required this.found,
    required this.matchCount,
    this.locatorValue,
    this.locatorStrategy,
  });

  final bool found;
  final int matchCount;
  final String? locatorValue;
  final String? locatorStrategy;
}

/// Launches a browser, navigates to a URL and validates/highlight objects.
class ObjectValidationService {
  ObjectValidationService({
    EventBus? eventBus,
  }) : _eventBus = eventBus ?? EventBus();

  final EventBus _eventBus;
  WebAutomationEngine? _engine;

  /// Validates [object] on [url] and returns the number of matched elements.
  Future<ObjectValidationResult> validate(
    TestObject object,
    String url,
  ) async {
    await _ensureEngine(headless: true);
    await _navigate(url);
    final result = await _engine!.validateObject(object);
    await _dispose();
    return ObjectValidationResult(
      found: result.found,
      matchCount: result.matchCount,
      locatorValue: result.locator.value,
      locatorStrategy: result.locator.strategy.name,
    );
  }

  /// Highlights the first element matched by [object] on [url].
  ///
  /// The browser is launched in non-headless mode so the user can see the
  /// highlight. The caller is responsible for closing the browser when done.
  Future<WebAutomationEngine> highlight(
    TestObject object,
    String url,
  ) async {
    await _ensureEngine(headless: false);
    await _navigate(url);
    await _engine!.highlightObject(object);
    return _engine!;
  }

  Future<void> _ensureEngine({required bool headless}) async {
    _engine = WebAutomationEngine();
    final context = ExecutionContext(
      runId: 'object-validation',
      profile: 'default',
      eventBus: _eventBus,
    );
    await _engine!.initialize(context);
    await _engine!.launchBrowser(headless: headless);
  }

  Future<void> _navigate(String url) async {
    final targetUrl = url.trim();
    if (targetUrl.isEmpty) {
      throw ArgumentError('URL is required');
    }
    await _engine!.client!.send('Page.navigate', params: {'url': targetUrl});
    // Give the page a short moment to settle before evaluating locators.
    await Future.delayed(const Duration(milliseconds: 800));
  }

  Future<void> _dispose() async {
    await _engine?.dispose();
    _engine = null;
  }
}
