import 'dart:io';

import '../../core/interfaces/execution_context.dart';
import '../../core/interfaces/keyword.dart';
import '../../protocols/cdp/cdp_client.dart';
import 'locator_engine.dart' as locator;
import 'web_automation_engine.dart';

/// Registry of built-in WebUI keywords.
final Map<String, Keyword> webKeywords = {
  'web.openBrowser': _OpenBrowserKeyword(),
  'web.navigateToUrl': _NavigateToUrlKeyword(),
  'web.back': _BackKeyword(),
  'web.forward': _ForwardKeyword(),
  'web.refresh': _RefreshKeyword(),
  'web.switchToWindowIndex': _SwitchToWindowIndexKeyword(),
  'web.switchToWindowTitle': _SwitchToWindowTitleKeyword(),
  'web.switchToWindowUrl': _SwitchToWindowUrlKeyword(),
  'web.click': _ClickKeyword(),
  'web.doubleClick': _DoubleClickKeyword(),
  'web.rightClick': _RightClickKeyword(),
  'web.setText': _SetTextKeyword(),
  'web.sendKeys': _SendKeysKeyword(),
  'web.clearText': _ClearTextKeyword(),
  'web.selectOptionByValue': _SelectOptionByValueKeyword(),
  'web.selectOptionByLabel': _SelectOptionByLabelKeyword(),
  'web.selectOptionByIndex': _SelectOptionByIndexKeyword(),
  'web.check': _CheckKeyword(),
  'web.uncheck': _UncheckKeyword(),
  'web.uploadFile': _UploadFileKeyword(),
  'web.verifyElementPresent': _VerifyElementPresentKeyword(),
  'web.waitForElementPresent': _WaitForElementPresentKeyword(),
  'web.waitForElementVisible': _WaitForElementVisibleKeyword(),
  'web.waitForElementClickable': _WaitForElementClickableKeyword(),
  'web.waitForElementNotPresent': _WaitForElementNotPresentKeyword(),
  'web.waitForElementNotVisible': _WaitForElementNotVisibleKeyword(),
  'web.waitForPageLoad': _WaitForPageLoadKeyword(),
  'web.delay': _DelayKeyword(),
  'web.takeScreenshot': _TakeScreenshotKeyword(),
  'web.closeBrowser': _CloseBrowserKeyword(),
};

WebAutomationEngine _engine(ExecutionContext context) {
  final engine = context.getEngine('web');
  if (engine is! WebAutomationEngine) {
    throw StateError('WebAutomationEngine not registered');
  }
  return engine;
}

class _OpenBrowserKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.openBrowser';

  @override
  String get displayName => 'Open Browser';

  @override
  String get category => 'WebUI';

  @override
  String get description => 'Opens a Chromium-based browser.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'url',
          type: KeywordValueType.string,
          required: false,
          description: 'URL to open after the browser starts',
        ),
        KeywordParameter(
          name: 'headless',
          type: KeywordValueType.boolean,
          required: false,
          description: 'Run in headless mode',
          defaultValue: false,
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['web'];

  @override
  int get defaultTimeoutMs => 30000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final explicitHeadless = arguments['headless'] as bool?;
    final headless = explicitHeadless ?? _shouldDefaultToHeadless();
    await engine.launchBrowser(
      executable: arguments['browser'] as String?,
      headless: headless,
    );
    return null;
  }

  static bool _shouldDefaultToHeadless() {
    // On Linux without a display server, Chrome cannot open a visible window.
    if (Platform.isLinux) {
      final display = Platform.environment['DISPLAY'];
      return display == null || display.isEmpty;
    }
    return false;
  }
}

class _NavigateToUrlKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.navigateToUrl';

  @override
  String get displayName => 'Navigate To URL';

  @override
  String get category => 'WebUI';

  @override
  String get description => 'Navigates the current browser tab to a URL.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'url',
          type: KeywordValueType.string,
          required: true,
          description: 'URL to navigate to',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['web'];

  @override
  int get defaultTimeoutMs => 30000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final url = arguments['url'] as String?;
    if (url == null || url.isEmpty) {
      throw ArgumentError('url is required');
    }
    await engine.client!.send('Page.navigate', params: {'url': url});
    return null;
  }
}

class _ClickKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.click';

  @override
  String get displayName => 'Click';

  @override
  String get category => 'WebUI';

  @override
  String get description => 'Clicks on an element.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator (CSS selector or XPath)',
        ),
        KeywordParameter(
          name: 'strategy',
          type: KeywordValueType.string,
          required: false,
          description: 'Locator strategy',
          defaultValue: 'cssSelector',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['web'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final locatorValue = arguments['locator'] as String? ?? '';
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) {
      throw Exception('Element not found: $locatorValue');
    }

    final check = await engine.actionabilityEngine!
        .waitForActionable(backendId);
    if (check.failed) {
      throw Exception(check.reason);
    }

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) {
      throw Exception('Could not resolve element object');
    }

    await engine.client!.send('Runtime.callFunctionOn', params: {
      'objectId': objectId,
      'functionDeclaration': '''function() {
        const el = this;
        if (!el) throw new Error('Element not found');
        el.focus();
        el.click();
      }''',
      'returnByValue': true,
    });
    return null;
  }
}

class _SetTextKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.setText';

  @override
  String get displayName => 'Set Text';

  @override
  String get category => 'WebUI';

  @override
  String get description => 'Sets text on an input element.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'text',
          type: KeywordValueType.string,
          required: true,
          description: 'Text to enter',
        ),
        KeywordParameter(
          name: 'clear',
          type: KeywordValueType.boolean,
          required: false,
          description: 'Clear existing text before entering',
          defaultValue: true,
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['web'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final locatorValue = arguments['locator'] as String? ?? '';
    final text = arguments['text'] as String? ?? '';
    final clear = (arguments['clear'] as bool?) ?? true;

    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) {
      throw Exception('Element not found: $locatorValue');
    }

    final check = await engine.actionabilityEngine!
        .waitForActionable(backendId, requireEnabled: true);
    if (check.failed) {
      throw Exception(check.reason);
    }

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) {
      throw Exception('Could not resolve element object');
    }

    await engine.client!.send('Runtime.callFunctionOn', params: {
      'objectId': objectId,
      'functionDeclaration': '''function(text, shouldClear) {
        const el = this;
        if (!el) throw new Error('Element not found');
        el.focus();
        if (shouldClear) el.value = '';
        el.value = text;
        el.dispatchEvent(new Event('input', { bubbles: true }));
        el.dispatchEvent(new Event('change', { bubbles: true }));
      }''',
      'arguments': [
        {'value': text},
        {'value': clear},
      ],
      'returnByValue': true,
    });
    return null;
  }
}

class _VerifyElementPresentKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.verifyElementPresent';

  @override
  String get displayName => 'Verify Element Present';

  @override
  String get category => 'WebUI';

  @override
  String get description => 'Verifies that an element is present in the DOM.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
      ];

  @override
  KeywordValueType? get returnType => KeywordValueType.boolean;

  @override
  List<String> get supportedEngineIds => const ['web'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final backendId = await _findElementWithFallbacks(engine, arguments);
    return backendId != null;
  }
}

class _TakeScreenshotKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.takeScreenshot';

  @override
  String get displayName => 'Take Screenshot';

  @override
  String get category => 'WebUI';

  @override
  String get description => 'Captures a screenshot of the current page.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => KeywordValueType.string;

  @override
  List<String> get supportedEngineIds => const ['web'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final response = await engine.client!.send('Page.captureScreenshot');
    return response.result?['data'] as String?;
  }
}

class _CloseBrowserKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.closeBrowser';

  @override
  String get displayName => 'Close Browser';

  @override
  String get category => 'WebUI';

  @override
  String get description => 'Closes the browser.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['web'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    await engine.dispose();
    return null;
  }
}

// ==================== Navigation keywords ====================

class _BackKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.back';
  @override
  String get displayName => 'Back';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Navigates back in browser history.';
  @override
  List<KeywordParameter> get parameters => const [];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    await engine.client!.send('Runtime.evaluate', params: {
      'expression': 'history.back()',
      'awaitPromise': true,
    });
    return null;
  }
}

class _ForwardKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.forward';
  @override
  String get displayName => 'Forward';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Navigates forward in browser history.';
  @override
  List<KeywordParameter> get parameters => const [];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    await engine.client!.send('Runtime.evaluate', params: {
      'expression': 'history.forward()',
      'awaitPromise': true,
    });
    return null;
  }
}

class _RefreshKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.refresh';
  @override
  String get displayName => 'Refresh';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Refreshes the current page.';
  @override
  List<KeywordParameter> get parameters => const [];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 30000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    await engine.client!.send('Page.reload');
    return null;
  }
}

class _SwitchToWindowIndexKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.switchToWindowIndex';
  @override
  String get displayName => 'Switch To Window Index';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Switches to a browser window by index.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'index',
          type: KeywordValueType.integer,
          required: true,
          description: 'Zero-based window index',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final index = (arguments['index'] as num?)?.toInt();
    if (index == null) throw ArgumentError('index is required');

    final targetsResponse = await engine.client!.send('Target.getTargets');
    final targets = targetsResponse.result?['targetInfos'] as List<dynamic>?;
    if (targets == null || index < 0 || index >= targets.length) {
      throw Exception('Window index $index is out of range');
    }
    final targetId = targets[index]['targetId'] as String?;
    if (targetId == null) throw Exception('Target ID not found');
    await engine.client!.send('Target.activateTarget', params: {
      'targetId': targetId,
    });
    return null;
  }
}

class _SwitchToWindowTitleKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.switchToWindowTitle';
  @override
  String get displayName => 'Switch To Window Title';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Switches to a browser window by title.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'title',
          type: KeywordValueType.string,
          required: true,
          description: 'Window title to match',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final title = arguments['title'] as String?;
    if (title == null || title.isEmpty) throw ArgumentError('title is required');

    final targetsResponse = await engine.client!.send('Target.getTargets');
    final targets = targetsResponse.result?['targetInfos'] as List<dynamic>?;
    if (targets == null) throw Exception('No targets found');

    for (final target in targets) {
      if ((target['title'] as String? ?? '').contains(title)) {
        await engine.client!.send('Target.activateTarget', params: {
          'targetId': target['targetId'] as String,
        });
        return null;
      }
    }
    throw Exception('No window with title "$title" found');
  }
}

class _SwitchToWindowUrlKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.switchToWindowUrl';
  @override
  String get displayName => 'Switch To Window URL';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Switches to a browser window by URL.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'url',
          type: KeywordValueType.string,
          required: true,
          description: 'Window URL to match',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final url = arguments['url'] as String?;
    if (url == null || url.isEmpty) throw ArgumentError('url is required');

    final targetsResponse = await engine.client!.send('Target.getTargets');
    final targets = targetsResponse.result?['targetInfos'] as List<dynamic>?;
    if (targets == null) throw Exception('No targets found');

    for (final target in targets) {
      if ((target['url'] as String? ?? '').contains(url)) {
        await engine.client!.send('Target.activateTarget', params: {
          'targetId': target['targetId'] as String,
        });
        return null;
      }
    }
    throw Exception('No window with URL "$url" found');
  }
}

// ==================== Element interaction keywords ====================

class _DoubleClickKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.doubleClick';
  @override
  String get displayName => 'Double Click';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Double-clicks on an element.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function() {
      const el = this;
      if (!el) throw new Error('Element not found');
      el.focus();
      ['mousedown', 'mouseup', 'click', 'mousedown', 'mouseup', 'click', 'dblclick']
        .forEach(type => el.dispatchEvent(new MouseEvent(type, { bubbles: true, cancelable: true, detail: 2 })));
    }''');
    return null;
  }
}

class _RightClickKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.rightClick';
  @override
  String get displayName => 'Right Click';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Right-clicks on an element.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function() {
      const el = this;
      if (!el) throw new Error('Element not found');
      el.focus();
      el.dispatchEvent(new MouseEvent('contextmenu', { bubbles: true, cancelable: true, button: 2 }));
    }''');
    return null;
  }
}

class _SendKeysKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.sendKeys';
  @override
  String get displayName => 'Send Keys';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Sends keyboard input to an element.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'text',
          type: KeywordValueType.string,
          required: true,
          description: 'Keys to send',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final text = arguments['text'] as String? ?? '';
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function(text) {
      const el = this;
      if (!el) throw new Error('Element not found');
      el.focus();
      el.value += text;
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }''', arguments: [{'value': text}]);
    return null;
  }
}

class _ClearTextKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.clearText';
  @override
  String get displayName => 'Clear Text';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Clears text from an input field.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function() {
      const el = this;
      if (!el) throw new Error('Element not found');
      el.value = '';
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }''');
    return null;
  }
}

class _SelectOptionByValueKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.selectOptionByValue';
  @override
  String get displayName => 'Select Option By Value';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Selects a dropdown option by value.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'value',
          type: KeywordValueType.string,
          required: true,
          description: 'Option value',
        ),
        KeywordParameter(
          name: 'isRegex',
          type: KeywordValueType.boolean,
          required: false,
          description: 'Use regex matching',
          defaultValue: false,
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final value = arguments['value'] as String? ?? '';
    final isRegex = (arguments['isRegex'] as bool?) ?? false;
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function(value, isRegex) {
      const el = this;
      if (!el) throw new Error('Element not found');
      const options = Array.from(el.options || []);
      const option = options.find(o => isRegex ? new RegExp(value).test(o.value) : o.value === value);
      if (!option) throw new Error('Option not found: ' + value);
      option.selected = true;
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }''', arguments: [{'value': value}, {'value': isRegex}]);
    return null;
  }
}

class _SelectOptionByLabelKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.selectOptionByLabel';
  @override
  String get displayName => 'Select Option By Label';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Selects a dropdown option by visible label.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'label',
          type: KeywordValueType.string,
          required: true,
          description: 'Option label',
        ),
        KeywordParameter(
          name: 'isRegex',
          type: KeywordValueType.boolean,
          required: false,
          description: 'Use regex matching',
          defaultValue: false,
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final label = arguments['label'] as String? ?? '';
    final isRegex = (arguments['isRegex'] as bool?) ?? false;
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function(label, isRegex) {
      const el = this;
      if (!el) throw new Error('Element not found');
      const options = Array.from(el.options || []);
      const option = options.find(o => isRegex ? new RegExp(label).test(o.text) : o.text === label);
      if (!option) throw new Error('Option not found: ' + label);
      option.selected = true;
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }''', arguments: [{'value': label}, {'value': isRegex}]);
    return null;
  }
}

class _SelectOptionByIndexKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.selectOptionByIndex';
  @override
  String get displayName => 'Select Option By Index';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Selects a dropdown option by index.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'index',
          type: KeywordValueType.integer,
          required: true,
          description: 'Zero-based option index',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final index = (arguments['index'] as num?)?.toInt();
    if (index == null) throw ArgumentError('index is required');
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function(index) {
      const el = this;
      if (!el) throw new Error('Element not found');
      if (index < 0 || index >= el.options.length) throw new Error('Index out of range: ' + index);
      el.options[index].selected = true;
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }''', arguments: [{'value': index}]);
    return null;
  }
}

class _CheckKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.check';
  @override
  String get displayName => 'Check';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Checks a checkbox or radio button.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function() {
      const el = this;
      if (!el) throw new Error('Element not found');
      el.checked = true;
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }''');
    return null;
  }
}

class _UncheckKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.uncheck';
  @override
  String get displayName => 'Uncheck';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Unchecks a checkbox.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function() {
      const el = this;
      if (!el) throw new Error('Element not found');
      el.checked = false;
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }''');
    return null;
  }
}

class _UploadFileKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.uploadFile';
  @override
  String get displayName => 'Upload File';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Sets a file path on a file input element.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'filePath',
          type: KeywordValueType.string,
          required: true,
          description: 'Absolute file path',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final filePath = arguments['filePath'] as String?;
    if (filePath == null || filePath.isEmpty) throw ArgumentError('filePath is required');
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) throw Exception('Element not found');

    final objectId = await _resolveObjectId(engine.client!, backendId);
    if (objectId == null) throw Exception('Could not resolve element object');

    await _runFunctionOnElement(engine.client!, objectId, '''function(filePath) {
      const el = this;
      if (!el) throw new Error('Element not found');
      if (el.type !== 'file') throw new Error('Element is not a file input');
      const dt = new DataTransfer();
      // Actual file contents cannot be set from JS for security reasons;
      // this sets the file name so form validation / UI tests can proceed.
      dt.items.add(new File([''], filePath.split(/\\\\|\//).pop()));
      el.files = dt.files;
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }''', arguments: [{'value': filePath}]);
    return null;
  }
}

// ==================== Wait keywords ====================

class _WaitForElementPresentKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.waitForElementPresent';
  @override
  String get displayName => 'Wait For Element Present';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Waits until the element is present in the DOM.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 10,
        ),
      ];
  @override
  KeywordValueType? get returnType => KeywordValueType.boolean;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 30000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final timeoutSeconds = (arguments['timeout'] as num?)?.toInt() ?? 10;
    final deadline = DateTime.now().add(Duration(seconds: timeoutSeconds));
    while (DateTime.now().isBefore(deadline)) {
      final backendId = await _findElementWithFallbacks(engine, arguments);
      if (backendId != null) return true;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return false;
  }
}

class _WaitForElementClickableKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.waitForElementClickable';
  @override
  String get displayName => 'Wait For Element Clickable';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Waits until the element is present and actionable.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 10,
        ),
      ];
  @override
  KeywordValueType? get returnType => KeywordValueType.boolean;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 30000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final timeoutSeconds = (arguments['timeout'] as num?)?.toInt() ?? 10;
    final backendId = await _findElementWithFallbacks(engine, arguments);
    if (backendId == null) return false;

    final result = await engine.actionabilityEngine!.waitForActionable(
      backendId,
      timeout: Duration(seconds: timeoutSeconds),
    );
    return result.passed;
  }
}

class _WaitForElementNotPresentKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.waitForElementNotPresent';
  @override
  String get displayName => 'Wait For Element Not Present';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Waits until the element is no longer present in the DOM.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 10,
        ),
      ];
  @override
  KeywordValueType? get returnType => KeywordValueType.boolean;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 30000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final timeoutSeconds = (arguments['timeout'] as num?)?.toInt() ?? 10;
    final deadline = DateTime.now().add(Duration(seconds: timeoutSeconds));
    while (DateTime.now().isBefore(deadline)) {
      final backendId = await _findElementWithFallbacks(engine, arguments);
      if (backendId == null) return true;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return false;
  }
}

class _WaitForElementNotVisibleKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.waitForElementNotVisible';
  @override
  String get displayName => 'Wait For Element Not Visible';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Waits until the element is no longer visible.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 10,
        ),
      ];
  @override
  KeywordValueType? get returnType => KeywordValueType.boolean;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 30000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final timeoutSeconds = (arguments['timeout'] as num?)?.toInt() ?? 10;
    final deadline = DateTime.now().add(Duration(seconds: timeoutSeconds));
    while (DateTime.now().isBefore(deadline)) {
      final backendId = await _findElementWithFallbacks(engine, arguments);
      if (backendId == null) return true;

      final objectId = await _resolveObjectId(engine.client!, backendId);
      if (objectId == null) return true;

      final visible = await _isElementVisible(engine.client!, objectId);
      if (!visible) return true;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return false;
  }
}

class _WaitForElementVisibleKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.waitForElementVisible';
  @override
  String get displayName => 'Wait For Element Visible';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Waits until the element is visible.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'locator',
          type: KeywordValueType.string,
          required: true,
          description: 'Element locator',
        ),
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 10,
        ),
      ];
  @override
  KeywordValueType? get returnType => KeywordValueType.boolean;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 30000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final timeoutSeconds = (arguments['timeout'] as num?)?.toInt() ?? 10;
    final deadline = DateTime.now().add(Duration(seconds: timeoutSeconds));
    while (DateTime.now().isBefore(deadline)) {
      final backendId = await _findElementWithFallbacks(engine, arguments);
      if (backendId != null) {
        final objectId = await _resolveObjectId(engine.client!, backendId);
        if (objectId != null) {
          final visible = await _isElementVisible(engine.client!, objectId);
          if (visible) return true;
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return false;
  }
}

class _WaitForPageLoadKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.waitForPageLoad';
  @override
  String get displayName => 'Wait For Page Load';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Waits for the page to fully load.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 30,
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 30000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final engine = _engine(context);
    final timeoutSeconds = (arguments['timeout'] as num?)?.toInt() ?? 30;
    final deadline = DateTime.now().add(Duration(seconds: timeoutSeconds));
    while (DateTime.now().isBefore(deadline)) {
      final response = await engine.client!.send('Runtime.evaluate', params: {
        'expression': 'document.readyState',
        'returnByValue': true,
      });
      if ((response.result?['result']?['value'] as String?) == 'complete') {
        return null;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return null;
  }
}

class _DelayKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'web.delay';
  @override
  String get displayName => 'Delay';
  @override
  String get category => 'WebUI';
  @override
  String get description => 'Pauses execution for the specified seconds.';
  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'seconds',
          type: KeywordValueType.integer,
          required: true,
          description: 'Time to wait in seconds',
        ),
      ];
  @override
  KeywordValueType? get returnType => null;
  @override
  List<String> get supportedEngineIds => const ['web'];
  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final seconds = (arguments['seconds'] as num?)?.toInt() ?? 1;
    await Future<void>.delayed(Duration(seconds: seconds));
    return null;
  }
}

locator.Locator _parseLocator(String value, String strategy) {
  switch (strategy) {
    case 'xpath':
      return locator.Locator(
        strategy: locator.LocatorStrategy.xpath,
        value: value,
      );
    case 'id':
      return locator.Locator(
        strategy: locator.LocatorStrategy.id,
        value: value,
      );
    case 'name':
      return locator.Locator(
        strategy: locator.LocatorStrategy.name,
        value: value,
      );
    case 'attribute':
      return locator.Locator(
        strategy: locator.LocatorStrategy.attribute,
        value: _normalizeAttributeSelector(value),
      );
    case 'cssSelector':
    default:
      return locator.Locator(
        strategy: locator.LocatorStrategy.cssSelector,
        value: value,
      );
  }
}

String _normalizeAttributeSelector(String value) {
  final trimmed = value.trim();
  if (trimmed.startsWith('[') && trimmed.endsWith(']')) return trimmed;
  return '[$trimmed]';
}

Future<String?> _resolveObjectId(CdpClient client, int backendNodeId) async {
  final response = await client.send('DOM.resolveNode', params: {
    'backendNodeId': backendNodeId,
  });
  return response.result?['object']?['objectId'] as String?;
}

Future<void> _runFunctionOnElement(
  CdpClient client,
  String objectId,
  String functionDeclaration, {
  List<Map<String, Object?>> arguments = const [],
}) async {
  await client.send('Runtime.callFunctionOn', params: {
    'objectId': objectId,
    'functionDeclaration': functionDeclaration,
    'arguments': arguments,
    'returnByValue': true,
  });
}

Future<bool> _isElementVisible(CdpClient client, String objectId) async {
  final response = await client.send('Runtime.callFunctionOn', params: {
    'objectId': objectId,
    'functionDeclaration': '''function() {
      const el = this;
      if (!el) return false;
      const rect = el.getBoundingClientRect();
      if (rect.width === 0 || rect.height === 0) return false;
      const style = window.getComputedStyle(el);
      return style.visibility !== 'hidden' &&
             style.display !== 'none' &&
             style.opacity !== '0';
    }''',
    'returnByValue': true,
  });
  return response.result?['result']?['value'] as bool? ?? false;
}

/// Tries to locate an element using the primary locator, then each fallback
/// locator defined in the object repository entry.
Future<int?> _findElementWithFallbacks(
  WebAutomationEngine engine,
  Map<String, Object?> arguments,
) async {
  final primaryValue = arguments['locator'] as String? ?? '';
  final primaryStrategy = arguments['strategy'] as String? ?? 'cssSelector';
  final candidates = <locator.Locator>[
    _parseLocator(primaryValue, primaryStrategy),
  ];

  final fallbackRaw = arguments['fallbackLocators'];
  if (fallbackRaw is List<dynamic>) {
    for (final item in fallbackRaw) {
      if (item is! Map<String, dynamic>) continue;
      candidates.add(_parseLocator(
        item['value'] as String? ?? '',
        item['strategy'] as String? ?? 'cssSelector',
      ));
    }
  }

  for (final candidate in candidates) {
    final id = await engine.locatorEngine!.findElement(candidate);
    if (id != null) return id;
  }
  return null;
}
