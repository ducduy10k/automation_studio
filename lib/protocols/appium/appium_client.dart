import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:logging/logging.dart' as logging;

/// Exception thrown when Appium communication fails.
class AppiumException implements Exception {
  const AppiumException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'AppiumException: $message';
}

/// A W3C WebDriver client for Appium.
class AppiumClient {
  AppiumClient({required this.baseUrl, this.defaultTimeout = const Duration(seconds: 30)});

  final String baseUrl;
  final Duration defaultTimeout;
  final _logger = logging.Logger('AppiumClient');
  final _dio = Dio();

  String? _sessionId;

  String? get sessionId => _sessionId;

  /// Creates a new Appium session.
  Future<void> createSession(Map<String, dynamic> capabilities) async {
    final response = await _post('/session', {
      'capabilities': {
        'alwaysMatch': capabilities,
        'firstMatch': [{}],
      },
    });

    _sessionId = response['value']?['sessionId'] as String?;
    if (_sessionId == null) {
      throw AppiumException('Failed to create Appium session');
    }
    _logger.info('Appium session created: $_sessionId');
  }

  /// Ends the current Appium session.
  Future<void> deleteSession() async {
    if (_sessionId == null) return;
    await _delete('/session/$_sessionId');
    _sessionId = null;
  }

  /// Finds an element by strategy and selector.
  Future<String?> findElement(String strategy, String selector) async {
    final response = await _post('/session/$_sessionId/element', {
      'using': strategy,
      'value': selector,
    });
    final element = response['value'] as Map<String, dynamic>?;
    if (element == null) return null;
    return element.values.first as String?;
  }

  /// Clicks an element.
  Future<void> click(String elementId) async {
    await _post('/session/$_sessionId/element/$elementId/click', {});
  }

  /// Sends text to an element.
  Future<void> setText(String elementId, String text) async {
    await _post('/session/$_sessionId/element/$elementId/value', {
      'text': text,
      'value': text.split(''),
    });
  }

  /// Clears text from an element.
  Future<void> clearText(String elementId) async {
    await _post('/session/$_sessionId/element/$elementId/clear', {});
  }

  /// Sends keys to an element without clearing existing text.
  Future<void> sendKeys(String elementId, String text) async {
    await _post('/session/$_sessionId/element/$elementId/value', {
      'text': text,
      'value': text.split(''),
    });
  }

  /// Hides the on-screen keyboard.
  Future<void> hideKeyboard() async {
    await _post('/session/$_sessionId/appium/device/hide_keyboard', {});
  }

  /// Gets the page source.
  Future<String> getPageSource() async {
    final response = await _get('/session/$_sessionId/source');
    return response['value'] as String? ?? '';
  }

  /// Gets the visible text of an element.
  Future<String> getText(String elementId) async {
    final response = await _get('/session/$_sessionId/element/$elementId/text');
    return response['value'] as String? ?? '';
  }

  /// Returns whether the element is displayed.
  Future<bool> isDisplayed(String elementId) async {
    final response = await _get('/session/$_sessionId/element/$elementId/displayed');
    return response['value'] as bool? ?? false;
  }

  /// Returns whether the element is selected/checked.
  Future<bool> isSelected(String elementId) async {
    final response = await _get('/session/$_sessionId/element/$elementId/selected');
    return response['value'] as bool? ?? false;
  }

  /// Gets the value of an element attribute.
  Future<String?> getAttribute(String elementId, String name) async {
    final response = await _get('/session/$_sessionId/element/$elementId/attribute/$name');
    return response['value'] as String?;
  }

  /// Takes a screenshot.
  Future<String> takeScreenshot() async {
    final response = await _get('/session/$_sessionId/screenshot');
    return response['value'] as String? ?? '';
  }

  /// Performs a touch swipe gesture.
  Future<void> swipe(int startX, int startY, int endX, int endY) async {
    await swipeWithDuration(startX, startY, endX, endY, 500);
  }

  /// Performs a touch swipe gesture with a custom duration.
  Future<void> swipeWithDuration(
    int startX,
    int startY,
    int endX,
    int endY,
    int durationMs,
  ) async {
    await _post('/session/$_sessionId/actions', {
      'actions': [
        {
          'type': 'pointer',
          'id': 'finger',
          'parameters': {'pointerType': 'touch'},
          'actions': [
            {'type': 'pointerMove', 'duration': 0, 'x': startX, 'y': startY},
            {'type': 'pointerDown', 'button': 0},
            {
              'type': 'pointerMove',
              'duration': durationMs,
              'origin': 'pointer',
              'x': endX - startX,
              'y': endY - startY,
            },
            {'type': 'pointerUp', 'button': 0},
          ],
        },
      ],
    });
  }

  /// Double-taps an element.
  Future<void> doubleTap(String elementId) async {
    await _post('/session/$_sessionId/actions', {
      'actions': [
        {
          'type': 'pointer',
          'id': 'finger',
          'parameters': {'pointerType': 'touch'},
          'actions': [
            _moveToElement(elementId),
            {'type': 'pointerDown', 'button': 0},
            {'type': 'pointerUp', 'button': 0},
            _moveToElement(elementId),
            {'type': 'pointerDown', 'button': 0},
            {'type': 'pointerUp', 'button': 0},
          ],
        },
      ],
    });
  }

  /// Long-presses an element for [durationMs] milliseconds.
  Future<void> longPress(String elementId, int durationMs) async {
    await _post('/session/$_sessionId/actions', {
      'actions': [
        {
          'type': 'pointer',
          'id': 'finger',
          'parameters': {'pointerType': 'touch'},
          'actions': [
            _moveToElement(elementId),
            {'type': 'pointerDown', 'button': 0},
            {'type': 'pause', 'duration': durationMs},
            {'type': 'pointerUp', 'button': 0},
          ],
        },
      ],
    });
  }

  /// Drags an element and drops it onto another element.
  Future<void> dragAndDrop(String sourceElementId, String targetElementId) async {
    await _post('/session/$_sessionId/actions', {
      'actions': [
        {
          'type': 'pointer',
          'id': 'finger',
          'parameters': {'pointerType': 'touch'},
          'actions': [
            _moveToElement(sourceElementId),
            {'type': 'pointerDown', 'button': 0},
            _moveToElement(targetElementId, durationMs: 500),
            {'type': 'pointerUp', 'button': 0},
          ],
        },
      ],
    });
  }

  Map<String, Object> _moveToElement(String elementId, {int durationMs = 0}) {
    return {
      'type': 'pointerMove',
      'duration': durationMs,
      'origin': elementId,
      'x': 0,
      'y': 0,
    };
  }

  /// Returns the device screen width in pixels.
  Future<int> getDeviceWidth() async {
    final response = await _get('/session/$_sessionId/window/rect');
    final rect = response['value'] as Map<String, dynamic>?;
    return (rect?['width'] as num?)?.toInt() ?? 0;
  }

  /// Returns the device screen height in pixels.
  Future<int> getDeviceHeight() async {
    final response = await _get('/session/$_sessionId/window/rect');
    final rect = response['value'] as Map<String, dynamic>?;
    return (rect?['height'] as num?)?.toInt() ?? 0;
  }

  /// Returns the current device orientation.
  Future<String> getOrientation() async {
    final response = await _get('/session/$_sessionId/orientation');
    return response['value'] as String? ?? '';
  }

  /// Sets the device orientation.
  Future<void> setOrientation(String orientation) async {
    await _post('/session/$_sessionId/orientation', {'orientation': orientation});
  }

  /// Returns the current automation context.
  Future<String> getCurrentContext() async {
    final response = await _get('/session/$_sessionId/context');
    return response['value'] as String? ?? '';
  }

  /// Returns all available context handles.
  Future<List<String>> getContexts() async {
    final response = await _get('/session/$_sessionId/contexts');
    final value = response['value'];
    if (value is List) {
      return value.cast<String>();
    }
    return const [];
  }

  /// Switches to the given automation context.
  Future<void> switchContext(String context) async {
    await _post('/session/$_sessionId/context', {'name': context});
  }

  /// Switches to a WebView context. Uses [context] if provided, otherwise
  /// selects the first available WebView context.
  Future<void> switchToWebView(String? context) async {
    final target = context ?? (await getContexts()).firstWhere(
          (c) => c.toUpperCase().contains('WEBVIEW'),
          orElse: () => 'NATIVE_APP',
        );
    await switchContext(target);
  }

  /// Switches back to the native app context.
  Future<void> switchToNativeApp() async {
    await switchContext('NATIVE_APP');
  }

  /// Presses the device back button.
  Future<void> pressBack() async {
    await _post('/session/$_sessionId/back', {});
  }

  /// Opens the system notification shade.
  Future<void> openNotifications() async {
    await _post('/session/$_sessionId/appium/device/open_notifications', {});
  }

  /// Executes a raw Appium mobile command.
  Future<Map<String, dynamic>> executeMobileCommand(
    String command,
    Map<String, dynamic> arguments,
  ) async {
    final response = await _post('/session/$_sessionId/execute/sync', {
      'script': 'mobile: $command',
      'args': [arguments],
    });
    final value = response['value'];
    if (value is Map<String, dynamic>) return value;
    return {'result': value};
  }

  Future<Map<String, dynamic>> _get(String path) async {
    return _request('GET', path, null);
  }

  Future<Map<String, dynamic>> _post(String path, Object? data) async {
    return _request('POST', path, data);
  }

  Future<Map<String, dynamic>> _delete(String path) async {
    return _request('DELETE', path, null);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path,
    Object? data,
  ) async {
    try {
      final response = await _dio.request<Object?>(
        '$baseUrl$path',
        data: data,
        options: Options(
          method: method,
          headers: {'Content-Type': 'application/json'},
        ),
      ).timeout(defaultTimeout);

      return jsonDecode(response.data?.toString() ?? '{}') as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppiumException(
        'Appium request failed: ${e.message}',
        statusCode: e.response?.statusCode,
      );
    } on TimeoutException {
      throw const AppiumException('Appium request timed out');
    }
  }
}
