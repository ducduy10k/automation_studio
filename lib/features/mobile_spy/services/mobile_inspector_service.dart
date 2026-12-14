import 'package:xml/xml.dart';

import '../../../engines/mobile/appium_server_manager.dart';
import '../../../protocols/appium/appium_client.dart';

/// Represents a node in the mobile UI hierarchy.
class MobileNode {
  const MobileNode({
    required this.id,
    required this.tag,
    required this.attributes,
    this.children = const [],
    this.text,
  });

  final String id;
  final String tag;
  final Map<String, String> attributes;
  final List<MobileNode> children;
  final String? text;

  String? get locator {
    final resourceId = attributes['resource-id'];
    if (resourceId != null && resourceId.isNotEmpty) return resourceId;

    final contentDesc = attributes['content-desc'];
    if (contentDesc != null && contentDesc.isNotEmpty) return contentDesc;

    final textValue = attributes['text'];
    if (textValue != null && textValue.isNotEmpty) return textValue;

    return null;
  }

  String get strategy {
    if (attributes['resource-id']?.isNotEmpty == true) return 'id';
    if (attributes['content-desc']?.isNotEmpty == true) return 'accessibility id';
    if (attributes['text']?.isNotEmpty == true) return 'xpath';
    return 'xpath';
  }
}

/// Inspects a mobile application through Appium.
class MobileInspectorService {
  MobileInspectorService();

  AppiumClient? _client;

  AppiumClient? get client => _client;

  /// Starts the Appium server and creates a session.
  Future<void> startSession({
    required String platformName,
    String? deviceName,
    String? appPath,
    String? bundleId,
    int appiumPort = 4723,
  }) async {
    await AppiumServerManager.start(port: appiumPort);

    _client = AppiumClient(baseUrl: 'http://localhost:$appiumPort');
    await _client!.createSession({
      'platformName': platformName,
      'automationName': platformName.toLowerCase() == 'android'
          ? 'UiAutomator2'
          : 'XCUITest',
      if (deviceName != null) 'deviceName': deviceName,
      if (appPath != null) 'app': appPath,
      if (bundleId != null) 'bundleId': bundleId,
    });
  }

  /// Ends the current session and stops the managed server.
  Future<void> stopSession() async {
    await _client?.deleteSession();
    _client = null;
    await AppiumServerManager.stop();
  }

  /// Returns the current page source as a parsed node tree.
  Future<List<MobileNode>> getNodeTree() async {
    if (_client == null) return const [];
    final source = await _client!.getPageSource();
    return _parseXml(source);
  }

  /// Captures a screenshot as a base64-encoded string.
  Future<String> takeScreenshot() async {
    if (_client == null) return '';
    return _client!.takeScreenshot();
  }

  /// Taps the element described by the node.
  Future<void> tapNode(MobileNode node) async {
    if (_client == null) return;
    final elementId = await _client!.findElement(node.strategy, node.locator ?? node.tag);
    if (elementId == null) throw Exception('Element not found: ${node.tag}');
    await _client!.click(elementId);
  }

  /// Enters text into the element described by the node.
  Future<void> setTextOnNode(MobileNode node, String text) async {
    if (_client == null) return;
    final elementId = await _client!.findElement(node.strategy, node.locator ?? node.tag);
    if (elementId == null) throw Exception('Element not found: ${node.tag}');
    await _client!.setText(elementId, text);
  }

  List<MobileNode> _parseXml(String source) {
    try {
      final document = XmlDocument.parse(source);
      final root = document.rootElement;
      return [_xmlToNode(root, '0')];
    } on Exception {
      return const [];
    }
  }

  MobileNode _xmlToNode(XmlElement element, String path) {
    final attributes = <String, String>{};
    for (final attr in element.attributes) {
      attributes[attr.name.local] = attr.value;
    }

    final children = <MobileNode>[];
    var index = 0;
    for (final child in element.childElements) {
      children.add(_xmlToNode(child, '$path-$index'));
      index++;
    }

    return MobileNode(
      id: path,
      tag: element.name.local,
      attributes: attributes,
      text: element.innerText.trim().isNotEmpty == true
          ? element.innerText.trim()
          : null,
      children: children,
    );
  }
}
