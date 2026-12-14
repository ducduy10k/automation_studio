import '../../core/interfaces/execution_context.dart';
import '../../core/interfaces/keyword.dart';
import 'mobile_automation_engine.dart';

/// Registry of built-in Mobile keywords.
final Map<String, Keyword> mobileKeywords = {
  'mobile.startApplication': _StartApplicationKeyword(),
  'mobile.startExistingApplication': _StartExistingApplicationKeyword(),
  'mobile.closeApplication': _CloseApplicationKeyword(),
  'mobile.tap': _TapKeyword(),
  'mobile.doubleTap': _DoubleTapKeyword(),
  'mobile.longPress': _LongPressKeyword(),
  'mobile.dragAndDrop': _DragAndDropKeyword(),
  'mobile.setText': _SetTextKeyword(),
  'mobile.clearText': _ClearTextKeyword(),
  'mobile.sendKeys': _SendKeysKeyword(),
  'mobile.hideKeyboard': _HideKeyboardKeyword(),
  'mobile.getText': _GetTextKeyword(),
  'mobile.getDeviceWidth': _GetDeviceWidthKeyword(),
  'mobile.getDeviceHeight': _GetDeviceHeightKeyword(),
  'mobile.getDeviceOrientation': _GetDeviceOrientationKeyword(),
  'mobile.setDeviceOrientation': _SetDeviceOrientationKeyword(),
  'mobile.switchToWebView': _SwitchToWebViewKeyword(),
  'mobile.switchToNativeApp': _SwitchToNativeAppKeyword(),
  'mobile.getCurrentContext': _GetCurrentContextKeyword(),
  'mobile.pressBack': _PressBackKeyword(),
  'mobile.openNotifications': _OpenNotificationsKeyword(),
  'mobile.executeMobileCommand': _ExecuteMobileCommandKeyword(),
  'mobile.verifyElementExist': _VerifyElementExistKeyword(),
  'mobile.verifyElementNotExist': _VerifyElementNotExistKeyword(),
  'mobile.verifyElementVisible': _VerifyElementVisibleKeyword(),
  'mobile.verifyElementNotVisible': _VerifyElementNotVisibleKeyword(),
  'mobile.verifyElementText': _VerifyElementTextKeyword(),
  'mobile.verifyElementChecked': _VerifyElementCheckedKeyword(),
  'mobile.verifyElementNotChecked': _VerifyElementNotCheckedKeyword(),
  'mobile.verifyElementHasAttribute': _VerifyElementHasAttributeKeyword(),
  'mobile.verifyElementNotHasAttribute': _VerifyElementNotHasAttributeKeyword(),
  'mobile.verifyElementAttributeValue': _VerifyElementAttributeValueKeyword(),
  'mobile.waitForElementPresent': _WaitForElementPresentKeyword(),
  'mobile.waitForElementNotPresent': _WaitForElementNotPresentKeyword(),
  'mobile.waitForElementHasAttribute': _WaitForElementHasAttributeKeyword(),
  'mobile.waitForElementNotHasAttribute': _WaitForElementNotHasAttributeKeyword(),
  'mobile.waitForElementAttributeValue': _WaitForElementAttributeValueKeyword(),
  'mobile.delay': _DelayKeyword(),
  'mobile.scrollToText': _ScrollToTextKeyword(),
  'mobile.swipe': _SwipeKeyword(),
  'mobile.swipeWithDuration': _SwipeWithDurationKeyword(),
  // Legacy aliases kept for backward compatibility.
  'mobile.closeSession': _CloseApplicationKeyword(),
  'mobile.verifyElementPresent': _VerifyElementExistKeyword(),
  'mobile.takeScreenshot': _TakeScreenshotKeyword(),
};

MobileAutomationEngine _engine(ExecutionContext context) {
  final engine = context.getEngine('mobile');
  if (engine is! MobileAutomationEngine) {
    throw StateError('MobileAutomationEngine not registered');
  }
  return engine;
}

class _StartApplicationKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.startApplication';

  @override
  String get displayName => 'Start Application';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Starts a mobile application session.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'platform',
          type: KeywordValueType.string,
          required: false,
          description:
              'Mobile platform (android or ios). Leave empty to use the run platform.',
        ),
        KeywordParameter(
          name: 'appPath',
          type: KeywordValueType.string,
          required: false,
          description: 'Path or URL to the application package',
        ),
        KeywordParameter(
          name: 'capabilities',
          type: KeywordValueType.map,
          required: false,
          description: 'Additional Appium desired capabilities',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 30000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute(id, arguments);
  }
}

class _StartExistingApplicationKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.startExistingApplication';

  @override
  String get displayName => 'Start Existing Application';

  @override
  String get category => 'Mobile';

  @override
  String get description =>
      'Starts an already-installed application by bundle ID or app package.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'platform',
          type: KeywordValueType.string,
          required: false,
          description:
              'Mobile platform (android or ios). Leave empty to use the run platform.',
        ),
        KeywordParameter(
          name: 'bundleId',
          type: KeywordValueType.string,
          required: true,
          description: 'Bundle ID (iOS) or app package (Android)',
        ),
        KeywordParameter(
          name: 'capabilities',
          type: KeywordValueType.map,
          required: false,
          description: 'Additional Appium desired capabilities',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 30000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute(id, arguments);
  }
}

class _CloseApplicationKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.closeApplication';

  @override
  String get displayName => 'Close Application';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Closes the current mobile application session.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    await _engine(context).dispose();
    return null;
  }
}

class _TapKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.tap';

  @override
  String get displayName => 'Tap';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Taps on a mobile element.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 10,
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.tap', arguments);
  }
}

class _DoubleTapKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.doubleTap';

  @override
  String get displayName => 'Double Tap';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Double-taps on a mobile element.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 10,
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.doubleTap', arguments);
  }
}

class _LongPressKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.longPress';

  @override
  String get displayName => 'Long Press';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Long-presses on a mobile element.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'duration',
          type: KeywordValueType.integer,
          required: false,
          description: 'Press duration in milliseconds',
          defaultValue: 2000,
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
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.longPress', arguments);
  }
}

class _DragAndDropKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.dragAndDrop';

  @override
  String get displayName => 'Drag And Drop';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Drags a mobile element and drops it onto another element.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'destinationObjectId',
          type: KeywordValueType.string,
          required: true,
          description: 'ID of the destination object to drop onto',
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
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.dragAndDrop', arguments);
  }
}

class _SetTextKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.setText';

  @override
  String get displayName => 'Set Text';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Enters text into a mobile input field.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'text',
          type: KeywordValueType.string,
          required: true,
          description: 'Text to enter',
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
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.setText', arguments);
  }
}

class _ClearTextKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.clearText';

  @override
  String get displayName => 'Clear Text';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Clears text from a mobile input field.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 10,
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.clearText', arguments);
  }
}

class _SendKeysKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.sendKeys';

  @override
  String get displayName => 'Send Keys';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Sends keystrokes to a mobile element without clearing it first.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'text',
          type: KeywordValueType.string,
          required: true,
          description: 'Keys to send',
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
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.sendKeys', arguments);
  }
}

class _HideKeyboardKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.hideKeyboard';

  @override
  String get displayName => 'Hide Keyboard';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Hides the on-screen keyboard.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.hideKeyboard', arguments);
  }
}

class _GetTextKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.getText';

  @override
  String get displayName => 'Get Text';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Gets text from a mobile element.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'timeout',
          type: KeywordValueType.integer,
          required: false,
          description: 'Timeout in seconds',
          defaultValue: 10,
        ),
      ];

  @override
  KeywordValueType? get returnType => KeywordValueType.string;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.getText', arguments);
  }
}

class _GetDeviceWidthKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.getDeviceWidth';

  @override
  String get displayName => 'Get Device Width';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Returns the width of the device screen in pixels.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => KeywordValueType.integer;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.getDeviceWidth', arguments);
  }
}

class _GetDeviceHeightKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.getDeviceHeight';

  @override
  String get displayName => 'Get Device Height';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Returns the height of the device screen in pixels.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => KeywordValueType.integer;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.getDeviceHeight', arguments);
  }
}

class _GetDeviceOrientationKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.getDeviceOrientation';

  @override
  String get displayName => 'Get Device Orientation';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Returns the current device orientation.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => KeywordValueType.string;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.getDeviceOrientation', arguments);
  }
}

class _SetDeviceOrientationKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.setDeviceOrientation';

  @override
  String get displayName => 'Set Device Orientation';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Sets the device orientation (PORTRAIT or LANDSCAPE).';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'orientation',
          type: KeywordValueType.string,
          required: true,
          description: 'Orientation value: PORTRAIT or LANDSCAPE',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.setDeviceOrientation', arguments);
  }
}

class _SwitchToWebViewKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.switchToWebView';

  @override
  String get displayName => 'Switch To WebView';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Switches the automation context to a WebView.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'context',
          type: KeywordValueType.string,
          required: false,
          description: 'WebView context name; uses the first WebView if omitted',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.switchToWebView', arguments);
  }
}

class _SwitchToNativeAppKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.switchToNativeApp';

  @override
  String get displayName => 'Switch To Native App';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Switches the automation context back to the native app.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.switchToNativeApp', arguments);
  }
}

class _GetCurrentContextKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.getCurrentContext';

  @override
  String get displayName => 'Get Current Context';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Returns the current automation context handle.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => KeywordValueType.string;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.getCurrentContext', arguments);
  }
}

class _PressBackKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.pressBack';

  @override
  String get displayName => 'Press Back';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Presses the device back button (Android).';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.pressBack', arguments);
  }
}

class _OpenNotificationsKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.openNotifications';

  @override
  String get displayName => 'Open Notifications';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Opens the system notification shade (Android).';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.openNotifications', arguments);
  }
}

class _ExecuteMobileCommandKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.executeMobileCommand';

  @override
  String get displayName => 'Execute Mobile Command';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Executes a raw Appium mobile command.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'command',
          type: KeywordValueType.string,
          required: true,
          description: 'Mobile command name, e.g. shell, performEditorAction',
        ),
        KeywordParameter(
          name: 'arguments',
          type: KeywordValueType.map,
          required: false,
          description: 'Command arguments',
        ),
      ];

  @override
  KeywordValueType? get returnType => KeywordValueType.map;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.executeMobileCommand', arguments);
  }
}

class _VerifyElementExistKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementExist';

  @override
  String get displayName => 'Verify Element Exists';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies that a mobile element exists.';

  @override
  List<KeywordParameter> get parameters => const [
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementExist', arguments);
  }
}

class _ScrollToTextKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.scrollToText';

  @override
  String get displayName => 'Scroll To Text';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Scrolls until the specified text is visible.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'text',
          type: KeywordValueType.string,
          required: true,
          description: 'Text to scroll to',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 30000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.scrollToText', arguments);
  }
}

class _SwipeKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.swipe';

  @override
  String get displayName => 'Swipe';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Performs a swipe gesture.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'startX',
          type: KeywordValueType.number,
          required: true,
          description: 'Start X coordinate',
        ),
        KeywordParameter(
          name: 'startY',
          type: KeywordValueType.number,
          required: true,
          description: 'Start Y coordinate',
        ),
        KeywordParameter(
          name: 'endX',
          type: KeywordValueType.number,
          required: true,
          description: 'End X coordinate',
        ),
        KeywordParameter(
          name: 'endY',
          type: KeywordValueType.number,
          required: true,
          description: 'End Y coordinate',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.swipe', arguments);
  }
}

class _SwipeWithDurationKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.swipeWithDuration';

  @override
  String get displayName => 'Swipe With Duration';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Performs a swipe gesture with a custom duration.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'startX',
          type: KeywordValueType.number,
          required: true,
          description: 'Start X coordinate',
        ),
        KeywordParameter(
          name: 'startY',
          type: KeywordValueType.number,
          required: true,
          description: 'Start Y coordinate',
        ),
        KeywordParameter(
          name: 'endX',
          type: KeywordValueType.number,
          required: true,
          description: 'End X coordinate',
        ),
        KeywordParameter(
          name: 'endY',
          type: KeywordValueType.number,
          required: true,
          description: 'End Y coordinate',
        ),
        KeywordParameter(
          name: 'duration',
          type: KeywordValueType.integer,
          required: false,
          description: 'Swipe duration in milliseconds',
          defaultValue: 500,
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.swipeWithDuration', arguments);
  }
}

class _TakeScreenshotKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.takeScreenshot';

  @override
  String get displayName => 'Take Screenshot';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Captures a screenshot of the mobile device.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => KeywordValueType.string;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.takeScreenshot', arguments);
  }
}

class _VerifyElementNotExistKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementNotExist';

  @override
  String get displayName => 'Verify Element Not Exists';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies that a mobile element does not exist.';

  @override
  List<KeywordParameter> get parameters => const [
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementNotExist', arguments);
  }
}

class _VerifyElementVisibleKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementVisible';

  @override
  String get displayName => 'Verify Element Visible';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies that a mobile element is visible.';

  @override
  List<KeywordParameter> get parameters => const [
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementVisible', arguments);
  }
}

class _VerifyElementNotVisibleKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementNotVisible';

  @override
  String get displayName => 'Verify Element Not Visible';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies that a mobile element is not visible.';

  @override
  List<KeywordParameter> get parameters => const [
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementNotVisible', arguments);
  }
}

class _VerifyElementTextKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementText';

  @override
  String get displayName => 'Verify Element Text';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies the text of a mobile element.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'text',
          type: KeywordValueType.string,
          required: true,
          description: 'Expected text',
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementText', arguments);
  }
}

class _VerifyElementCheckedKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementChecked';

  @override
  String get displayName => 'Verify Element Checked';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies that a mobile element is checked/selected.';

  @override
  List<KeywordParameter> get parameters => const [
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementChecked', arguments);
  }
}

class _VerifyElementNotCheckedKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementNotChecked';

  @override
  String get displayName => 'Verify Element Not Checked';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies that a mobile element is not checked/selected.';

  @override
  List<KeywordParameter> get parameters => const [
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementNotChecked', arguments);
  }
}

class _VerifyElementHasAttributeKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementHasAttribute';

  @override
  String get displayName => 'Verify Element Has Attribute';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies that a mobile element has an attribute.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'attribute',
          type: KeywordValueType.string,
          required: true,
          description: 'Attribute name',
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementHasAttribute', arguments);
  }
}

class _VerifyElementNotHasAttributeKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementNotHasAttribute';

  @override
  String get displayName => 'Verify Element Not Has Attribute';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies that a mobile element does not have an attribute.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'attribute',
          type: KeywordValueType.string,
          required: true,
          description: 'Attribute name',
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementNotHasAttribute', arguments);
  }
}

class _VerifyElementAttributeValueKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.verifyElementAttributeValue';

  @override
  String get displayName => 'Verify Element Attribute Value';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Verifies the value of a mobile element attribute.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'attribute',
          type: KeywordValueType.string,
          required: true,
          description: 'Attribute name',
        ),
        KeywordParameter(
          name: 'value',
          type: KeywordValueType.string,
          required: true,
          description: 'Expected attribute value',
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.verifyElementAttributeValue', arguments);
  }
}

class _WaitForElementPresentKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.waitForElementPresent';

  @override
  String get displayName => 'Wait For Element Present';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Waits until a mobile element is present.';

  @override
  List<KeywordParameter> get parameters => const [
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.waitForElementPresent', arguments);
  }
}

class _WaitForElementNotPresentKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.waitForElementNotPresent';

  @override
  String get displayName => 'Wait For Element Not Present';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Waits until a mobile element is no longer present.';

  @override
  List<KeywordParameter> get parameters => const [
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.waitForElementNotPresent', arguments);
  }
}

class _WaitForElementHasAttributeKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.waitForElementHasAttribute';

  @override
  String get displayName => 'Wait For Element Has Attribute';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Waits until a mobile element has an attribute.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'attribute',
          type: KeywordValueType.string,
          required: true,
          description: 'Attribute name',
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.waitForElementHasAttribute', arguments);
  }
}

class _WaitForElementNotHasAttributeKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.waitForElementNotHasAttribute';

  @override
  String get displayName => 'Wait For Element Not Has Attribute';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Waits until a mobile element no longer has an attribute.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'attribute',
          type: KeywordValueType.string,
          required: true,
          description: 'Attribute name',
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.waitForElementNotHasAttribute', arguments);
  }
}

class _WaitForElementAttributeValueKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.waitForElementAttributeValue';

  @override
  String get displayName => 'Wait For Element Attribute Value';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Waits until a mobile element attribute has the expected value.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'attribute',
          type: KeywordValueType.string,
          required: true,
          description: 'Attribute name',
        ),
        KeywordParameter(
          name: 'value',
          type: KeywordValueType.string,
          required: true,
          description: 'Expected attribute value',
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
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  bool get requiresObject => true;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return _engine(context).execute('mobile.waitForElementAttributeValue', arguments);
  }
}

class _DelayKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'mobile.delay';

  @override
  String get displayName => 'Delay';

  @override
  String get category => 'Mobile';

  @override
  String get description => 'Pauses execution for a fixed number of seconds.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'seconds',
          type: KeywordValueType.integer,
          required: true,
          description: 'Seconds to wait',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['mobile'];

  @override
  int get defaultTimeoutMs => 10000;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    final seconds = (arguments['seconds'] as num?)?.toInt() ?? 1;
    await Future.delayed(Duration(seconds: seconds));
    return null;
  }
}
