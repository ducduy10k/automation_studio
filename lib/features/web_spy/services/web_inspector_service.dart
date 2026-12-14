import '../../../protocols/cdp/cdp_client.dart';

/// Represents a captured DOM element for the Object Repository.
class CapturedElement {
  const CapturedElement({
    required this.backendNodeId,
    required this.nodeId,
    required this.nodeName,
    this.attributes = const {},
    this.cssSelector,
    this.xpath,
    this.text,
  });

  final int backendNodeId;
  final int nodeId;
  final String nodeName;
  final Map<String, String> attributes;
  final String? cssSelector;
  final String? xpath;
  final String? text;

  Map<String, dynamic> toJson() => {
        'backendNodeId': backendNodeId,
        'nodeId': nodeId,
        'nodeName': nodeName,
        'attributes': attributes,
        'cssSelector': cssSelector,
        'xpath': xpath,
        'text': text,
      };
}

/// Inspects a live web page through CDP for the Web Spy feature.
class WebInspectorService {
  WebInspectorService(this._client);

  final CdpClient _client;

  /// Enables DOM and Overlay domains.
  Future<void> initialize() async {
    await _client.send('DOM.enable');
    await _client.send('Overlay.enable');
  }

  /// Returns the full document root node.
  Future<Map<String, dynamic>> getDocument() async {
    final response = await _client.send('DOM.getDocument');
    return response.result?['root'] as Map<String, dynamic>? ?? {};
  }

  /// Resolves a node ID to its box model and attributes.
  Future<CapturedElement?> inspectNode(int nodeId) async {
    final response = await _client.send('DOM.describeNode', params: {
      'nodeId': nodeId,
      'depth': 0,
    });

    final node = response.result?['node'] as Map<String, dynamic>?;
    if (node == null) return null;

    final backendNodeId = node['backendNodeId'] as int? ?? 0;
    final nodeName = node['nodeName'] as String? ?? '';
    final rawAttributes = node['attributes'] as List<dynamic>?;
    final attributes = <String, String>{};
    if (rawAttributes != null) {
      for (var i = 0; i < rawAttributes.length - 1; i += 2) {
        attributes[rawAttributes[i] as String] = rawAttributes[i + 1] as String;
      }
    }

    final cssSelector = await _generateCssSelector(nodeId, attributes);
    final xpath = await _generateXPath(nodeId);
    final text = await _getNodeText(nodeId);

    return CapturedElement(
      backendNodeId: backendNodeId,
      nodeId: nodeId,
      nodeName: nodeName,
      attributes: attributes,
      cssSelector: cssSelector,
      xpath: xpath,
      text: text,
    );
  }

  /// Highlights an element on the page.
  Future<void> highlightNode(int nodeId) async {
    await _client.send('Overlay.highlightNode', params: {
      'highlightConfig': {
        'showInfo': true,
        'contentColor': {'r': 96, 'g': 165, 'b': 250, 'a': 0.5},
        'paddingColor': {'r': 96, 'g': 165, 'b': 250, 'a': 0.5},
        'borderColor': {'r': 37, 'g': 99, 'b': 235, 'a': 1.0},
      },
      'nodeId': nodeId,
    });
  }

  /// Clears all highlights.
  Future<void> clearHighlight() async {
    await _client.send('Overlay.hideHighlight');
  }

  Future<String?> _generateCssSelector(
    int nodeId,
    Map<String, String> attributes,
  ) async {
    final id = attributes['id'];
    if (id != null && id.isNotEmpty) return '#$id';

    final classes = attributes['class'];
    if (classes != null && classes.trim().isNotEmpty) {
      final classList = classes.trim().split(RegExp(r'\s+'));
      if (classList.isNotEmpty) {
        return '${attributes['tagName']?.toLowerCase() ?? '*'}.${classList.first}';
      }
    }

    return null;
  }

  Future<String?> _generateXPath(int nodeId) async {
    final response = await _client.send('Runtime.evaluate', params: {
      'expression': '''(function(nodeId){
        const el = document.querySelectorAll('*')[nodeId];
        if(!el) return null;
        const getPath = function(e){
          if(e.id) return 'id("' + e.id + '")';
          if(e === document.body) return e.tagName;
          let ix = 0;
          const siblings = e.parentNode ? e.parentNode.childNodes : [];
          for(let i = 0; i < siblings.length; i++){
            const sibling = siblings[i];
            if(sibling === e) return getPath(e.parentNode) + '/' + e.tagName + '[' + (ix + 1) + ']';
            if(sibling.nodeType === 1 && sibling.tagName === e.tagName) ix++;
          }
          return '';
        };
        return getPath(el);
      })($nodeId)''',
      'returnByValue': true,
    });
    return response.result?['result']?['value'] as String?;
  }

  Future<String?> _getNodeText(int nodeId) async {
    final response = await _client.send('Runtime.evaluate', params: {
      'expression': '''(function(nodeId){
        const el = document.querySelectorAll('*')[nodeId];
        return el ? el.textContent.trim() : null;
      })($nodeId)''',
      'returnByValue': true,
    });
    return response.result?['result']?['value'] as String?;
  }
}
