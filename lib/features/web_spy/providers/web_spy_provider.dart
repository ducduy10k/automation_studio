import 'package:riverpod/riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/interfaces/test_case.dart';
import '../../../engines/web/web_automation_engine.dart';
import '../../object_repository/models/test_object.dart';
import '../services/web_inspector_service.dart';
import '../services/web_recorder_service.dart';

/// Provider for the active web spy session.
final webSpySessionProvider = StateNotifierProvider<WebSpySessionNotifier, WebSpySessionState>((ref) {
  return WebSpySessionNotifier();
});

class WebSpySessionState {
  const WebSpySessionState({
    this.engine,
    this.inspector,
    this.isConnecting = false,
    this.error,
    this.selectedNodeId,
    this.selectedElement,
  });

  final WebAutomationEngine? engine;
  final WebInspectorService? inspector;
  final bool isConnecting;
  final String? error;
  final int? selectedNodeId;
  final CapturedElement? selectedElement;

  WebSpySessionState copyWith({
    WebAutomationEngine? engine,
    WebInspectorService? inspector,
    bool? isConnecting,
    String? error,
    int? selectedNodeId,
    CapturedElement? selectedElement,
  }) {
    return WebSpySessionState(
      engine: engine ?? this.engine,
      inspector: inspector ?? this.inspector,
      isConnecting: isConnecting ?? this.isConnecting,
      error: error ?? this.error,
      selectedNodeId: selectedNodeId ?? this.selectedNodeId,
      selectedElement: selectedElement ?? this.selectedElement,
    );
  }
}

class WebSpySessionNotifier extends StateNotifier<WebSpySessionState> {
  WebSpySessionNotifier() : super(const WebSpySessionState());

  Future<void> startSession({bool headless = false}) async {
    state = state.copyWith(isConnecting: true, error: null);
    try {
      final engine = WebAutomationEngine();
      await engine.launchBrowser(headless: headless);
      final inspector = WebInspectorService(engine.client!);
      await inspector.initialize();
      state = state.copyWith(
        engine: engine,
        inspector: inspector,
        isConnecting: false,
      );
    } on Failure catch (e) {
      state = state.copyWith(isConnecting: false, error: e.message);
    } on Exception catch (e) {
      state = state.copyWith(isConnecting: false, error: e.toString());
    }
  }

  Future<void> navigate(String url) async {
    final engine = state.engine;
    if (engine == null) return;
    await engine.client!.send('Page.navigate', params: {'url': url});
  }

  Future<void> selectNode(int nodeId) async {
    final inspector = state.inspector;
    if (inspector == null) return;
    await inspector.highlightNode(nodeId);
    final element = await inspector.inspectNode(nodeId);
    state = state.copyWith(
      selectedNodeId: nodeId,
      selectedElement: element,
    );
  }

  Future<void> clearHighlight() async {
    await state.inspector?.clearHighlight();
  }

  Future<void> stopSession() async {
    await state.engine?.dispose();
    state = const WebSpySessionState();
  }

  /// Converts the currently selected element into a [TestObject].
  TestObject? createObjectFromSelection({required String name}) {
    final element = state.selectedElement;
    if (element == null) return null;
    return WebRecorderService.createObject(element, name: name);
  }

  /// Generates test steps for the currently selected element.
  List<TestStep> createStepsFromSelection({
    String name = '',
    String? textToEnter,
  }) {
    final element = state.selectedElement;
    if (element == null) return const [];
    final objectName = name.isEmpty ? element.nodeName : name;
    final object = WebRecorderService.createObject(element, name: objectName);
    final steps = <TestStep>[
      WebRecorderService.createVerifyStep(object),
    ];
    if (textToEnter != null && textToEnter.isNotEmpty) {
      steps.add(WebRecorderService.createSetTextStep(object, textToEnter));
    } else {
      steps.add(WebRecorderService.createClickStep(object));
    }
    return steps;
  }
}
