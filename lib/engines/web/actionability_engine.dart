import '../../protocols/cdp/cdp_client.dart';

/// Result of an actionability check.
class ActionabilityResult {
  const ActionabilityResult({required this.passed, this.reason});

  final bool passed;
  final String? reason;

  bool get failed => !passed;
}

/// Verifies that an element is in a state that allows interaction.
class ActionabilityEngine {
  ActionabilityEngine(this._client);

  final CdpClient _client;

  /// Performs a full actionability check on an element.
  Future<ActionabilityResult> check(
    int backendNodeId, {
    bool requireEnabled = true,
  }) async {
    final objectId = await _resolveObjectId(backendNodeId);
    if (objectId == null) {
      return const ActionabilityResult(
        passed: false,
        reason: 'Element does not exist or is detached',
      );
    }

    final visible = await _isVisible(objectId);
    if (!visible) {
      return const ActionabilityResult(
        passed: false,
        reason: 'Element is not visible',
      );
    }

    if (requireEnabled) {
      final enabled = await _isEnabled(objectId);
      if (!enabled) {
        return const ActionabilityResult(
          passed: false,
          reason: 'Element is disabled',
        );
      }
    }

    return const ActionabilityResult(passed: true);
  }

  /// Waits for an element to become actionable within the timeout.
  Future<ActionabilityResult> waitForActionable(
    int backendNodeId, {
    bool requireEnabled = true,
    Duration timeout = const Duration(seconds: 5),
    Duration pollInterval = const Duration(milliseconds: 100),
  }) async {
    final deadline = DateTime.now().add(timeout);

    while (DateTime.now().isBefore(deadline)) {
      final result = await check(
        backendNodeId,
        requireEnabled: requireEnabled,
      );
      if (result.passed) return result;
      await Future<void>.delayed(pollInterval);
    }

    return ActionabilityResult(
      passed: false,
      reason: 'Element did not become actionable within ${timeout.inMilliseconds}ms',
    );
  }

  Future<String?> _resolveObjectId(int backendNodeId) async {
    try {
      final response = await _client.send('DOM.resolveNode', params: {
        'backendNodeId': backendNodeId,
      });
      return response.result?['object']?['objectId'] as String?;
    } on Exception {
      return null;
    }
  }

  Future<bool> _isVisible(String objectId) async {
    final response = await _client.send('Runtime.callFunctionOn', params: {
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

  Future<bool> _isEnabled(String objectId) async {
    final response = await _client.send('Runtime.callFunctionOn', params: {
      'objectId': objectId,
      'functionDeclaration': '''function() {
        const el = this;
        return !el.disabled;
      }''',
      'returnByValue': true,
    });
    return response.result?['result']?['value'] as bool? ?? true;
  }
}
