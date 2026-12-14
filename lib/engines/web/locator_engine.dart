import '../../protocols/cdp/cdp_client.dart';

/// Strategy used to locate a DOM element.
enum LocatorStrategy {
  id,
  name,
  cssSelector,
  xpath,
  tagName,
  text,
  partialText,
  ariaRole,
  accessibleName,
  attribute,
}

/// A resolved locator ready to be evaluated in the browser.
class Locator {
  const Locator({
    required this.strategy,
    required this.value,
    this.attributes = const {},
    this.index,
  });

  final LocatorStrategy strategy;
  final String value;
  final Map<String, String> attributes;
  final int? index;
}

/// Result of validating a locator against the current page.
class LocatorValidationResult {
  const LocatorValidationResult({
    required this.locator,
    required this.matchCount,
    this.nodeId,
  });

  final Locator locator;
  final int matchCount;
  final int? nodeId;

  bool get isUnique => matchCount == 1;
  bool get found => matchCount > 0;
}

/// Generates and executes DOM locators using CDP.
class LocatorEngine {
  LocatorEngine(this._client);

  final CdpClient _client;

  /// Finds elements matching the locator and returns their backend node IDs.
  Future<List<int>> findElements(Locator locator) async {
    final script = _buildFindScript(locator);
    final response = await _client.send('Runtime.evaluate', params: {
      'expression': script,
      'returnByValue': false,
      'awaitPromise': true,
    });

    final objectId = response.result?['result']?['objectId'] as String?;
    if (objectId == null) return [];

    final propertiesResponse = await _client.send('Runtime.getProperties', params: {
      'objectId': objectId,
      'ownProperties': true,
    });

    final backendIds = <int>[];
    final properties = propertiesResponse.result?['result'] as List<dynamic>?;
    if (properties == null) return [];

    for (final prop in properties) {
      final propMap = prop as Map<String, dynamic>;
      final value = propMap['value'] as Map<String, dynamic>?;
      if (value == null) continue;
      final elementObjectId = value['objectId'] as String?;
      if (elementObjectId == null) continue;

      final nodeResponse = await _client.send('DOM.requestNode', params: {
        'objectId': elementObjectId,
      });
      final backendNodeId = nodeResponse.result?['nodeId'] as int?;
      if (backendNodeId != null) {
        backendIds.add(backendNodeId);
      }
    }

    return backendIds;
  }

  /// Returns a single element or null if not found or not unique.
  Future<int?> findElement(Locator locator) async {
    final elements = await findElements(locator);
    if (elements.isEmpty) return null;
    if (locator.index != null) {
      final index = locator.index!;
      if (index < 0 || index >= elements.length) return null;
      return elements[index];
    }
    if (elements.length > 1) return null;
    return elements.first;
  }

  /// Counts how many elements match [locator] on the current page.
  Future<int> countElements(Locator locator) async {
    final elements = await findElements(locator);
    return elements.length;
  }

  /// Highlights the element identified by [nodeId] in the browser.
  Future<void> highlightElement(int nodeId) async {
    await _client.send('Overlay.enable');
    await _client.send('Overlay.highlightNode', params: {
      'highlightConfig': {
        'showInfo': true,
        'contentColor': {'r': 0.18, 'g': 0.56, 'b': 1.0, 'a': 0.4},
        'paddingColor': {'r': 0.18, 'g': 0.56, 'b': 1.0, 'a': 0.2},
        'borderColor': {'r': 0.0, 'g': 0.4, 'b': 1.0, 'a': 0.8},
      },
      'nodeId': nodeId,
    });
  }

  /// Generates a stable CSS selector for an element given its backend node ID.
  Future<String?> generateSelector(int backendNodeId) async {
    final response = await _client.send('DOM.describeNode', params: {
      'backendNodeId': backendNodeId,
      'depth': 0,
    });

    final node = response.result?['node'] as Map<String, dynamic>?;
    if (node == null) return null;

    final attributes = node['attributes'] as List<dynamic>?;
    final id = _attributeValue(attributes, 'id');
    if (id != null && id.isNotEmpty) return '#$id';

    final nodeName = (node['nodeName'] as String?)?.toLowerCase() ?? '*';
    final classes = _attributeValue(attributes, 'class');
    if (classes != null && classes.trim().isNotEmpty) {
      final classList = classes.trim().split(RegExp(r'\s+'));
      if (classList.isNotEmpty) {
        return '$nodeName.${classList.first}';
      }
    }
    return nodeName;
  }

  String _buildFindScript(Locator locator) {
    switch (locator.strategy) {
      case LocatorStrategy.id:
        return '(function(){return Array.from(document.querySelectorAll("#${_escape(locator.value)}"));})()';
      case LocatorStrategy.name:
        return '(function(){return Array.from(document.querySelectorAll("[name=\\"${_escape(locator.value)}\\"]"));})()';
      case LocatorStrategy.cssSelector:
        return '(function(){return Array.from(document.querySelectorAll("${_escape(locator.value)}"));})()';
      case LocatorStrategy.xpath:
        return '(function(){const iter=document.evaluate("${_escape(locator.value)}",document,null,XPathResult.ORDERED_NODE_ITERATOR_TYPE,null);const r=[];let n;while((n=iter.iterateNext()))r.push(n);return r;})()';
      case LocatorStrategy.tagName:
        return '(function(){return Array.from(document.getElementsByTagName("${_escape(locator.value)}"));})()';
      case LocatorStrategy.text:
        return '(function(){return Array.from(document.querySelectorAll("*")).filter(e=>e.textContent && e.textContent.trim()==="${_escape(locator.value)}");})()';
      case LocatorStrategy.partialText:
        return '(function(){return Array.from(document.querySelectorAll("*")).filter(e=>e.textContent && e.textContent.trim().includes("${_escape(locator.value)}"));})()';
      case LocatorStrategy.ariaRole:
        return '(function(){return Array.from(document.querySelectorAll("[role=\\"${_escape(locator.value)}\\"]"));})()';
      case LocatorStrategy.accessibleName:
        return '(function(){return Array.from(document.querySelectorAll("*")).filter(e=>e.getAttribute("aria-label")==="${_escape(locator.value)}"||e.getAttribute("aria-labelledby")==="${_escape(locator.value)}");})()';
      case LocatorStrategy.attribute:
        final attrs = locator.attributes.entries
            .map((e) => '[${_escape(e.key)}="${_escape(e.value)}"]')
            .join('');
        return '(function(){return Array.from(document.querySelectorAll("$attrs"));})()';
    }
  }

  String? _attributeValue(List<dynamic>? attributes, String name) {
    if (attributes == null) return null;
    for (var i = 0; i < attributes.length - 1; i += 2) {
      if (attributes[i] == name) {
        return attributes[i + 1] as String?;
      }
    }
    return null;
  }

  String _escape(String value) {
    return value.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  }
}
