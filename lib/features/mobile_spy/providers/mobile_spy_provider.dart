import 'package:riverpod/riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/interfaces/test_case.dart';
import '../../../engines/mobile/device_manager.dart';
import '../../object_repository/models/test_object.dart';
import '../services/mobile_inspector_service.dart';
import '../services/mobile_recorder_service.dart';

/// Provider for the active mobile spy session.
final mobileSpySessionProvider =
    StateNotifierProvider<MobileSpySessionNotifier, MobileSpySessionState>(
  (ref) => MobileSpySessionNotifier(),
);

/// Provider that lists connected Android devices.
final androidDevicesProvider = FutureProvider<List<AndroidDevice>>((ref) async {
  return AndroidDeviceManager.listDevices();
});

class MobileSpySessionState {
  const MobileSpySessionState({
    this.service,
    this.isConnecting = false,
    this.error,
    this.screenshotBase64,
    this.nodes = const [],
    this.selectedNode,
    this.platformName = 'Android',
    this.deviceName,
    this.appPath,
  });

  final MobileInspectorService? service;
  final bool isConnecting;
  final String? error;
  final String? screenshotBase64;
  final List<MobileNode> nodes;
  final MobileNode? selectedNode;
  final String platformName;
  final String? deviceName;
  final String? appPath;

  MobileSpySessionState copyWith({
    MobileInspectorService? service,
    bool? isConnecting,
    String? error,
    String? screenshotBase64,
    List<MobileNode>? nodes,
    MobileNode? selectedNode,
    String? platformName,
    String? deviceName,
    String? appPath,
  }) {
    return MobileSpySessionState(
      service: service ?? this.service,
      isConnecting: isConnecting ?? this.isConnecting,
      error: error,
      screenshotBase64: screenshotBase64 ?? this.screenshotBase64,
      nodes: nodes ?? this.nodes,
      selectedNode: selectedNode ?? this.selectedNode,
      platformName: platformName ?? this.platformName,
      deviceName: deviceName ?? this.deviceName,
      appPath: appPath ?? this.appPath,
    );
  }
}

class MobileSpySessionNotifier
    extends StateNotifier<MobileSpySessionState> {
  MobileSpySessionNotifier() : super(const MobileSpySessionState());

  void setPlatform(String platform) {
    state = state.copyWith(platformName: platform);
  }

  void setDevice(String? device) {
    state = state.copyWith(deviceName: device);
  }

  void setAppPath(String? path) {
    state = state.copyWith(appPath: path);
  }

  Future<void> startSession() async {
    state = state.copyWith(isConnecting: true, error: null);
    try {
      final service = MobileInspectorService();
      await service.startSession(
        platformName: state.platformName,
        deviceName: state.deviceName,
        appPath: state.appPath,
      );
      final screenshot = await service.takeScreenshot();
      final nodes = await service.getNodeTree();
      state = state.copyWith(
        service: service,
        isConnecting: false,
        screenshotBase64: screenshot,
        nodes: nodes,
      );
    } on Failure catch (e) {
      state = state.copyWith(isConnecting: false, error: e.message);
    } on Exception catch (e) {
      state = state.copyWith(isConnecting: false, error: e.toString());
    }
  }

  Future<void> refresh() async {
    final service = state.service;
    if (service == null) return;
    try {
      final screenshot = await service.takeScreenshot();
      final nodes = await service.getNodeTree();
      state = state.copyWith(
        screenshotBase64: screenshot,
        nodes: nodes,
      );
    } on Exception catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> tapNode(MobileNode node) async {
    final service = state.service;
    if (service == null) return;
    await service.tapNode(node);
    await refresh();
  }

  Future<void> setTextOnNode(MobileNode node, String text) async {
    final service = state.service;
    if (service == null) return;
    await service.setTextOnNode(node, text);
    await refresh();
  }

  void selectNode(MobileNode node) {
    state = state.copyWith(selectedNode: node);
  }

  Future<void> stopSession() async {
    await state.service?.stopSession();
    state = const MobileSpySessionState();
  }

  /// Converts the currently selected node into a [TestObject].
  TestObject? createObjectFromSelection({required String name}) {
    final node = state.selectedNode;
    if (node == null) return null;
    return MobileRecorderService.createObject(node, name: name);
  }

  /// Generates test steps for the currently selected node.
  List<TestStep> createStepsFromSelection({
    String name = '',
    String? textToEnter,
  }) {
    final node = state.selectedNode;
    if (node == null) return const [];
    final objectName = name.isEmpty ? node.tag : name;
    final object = MobileRecorderService.createObject(node, name: objectName);
    final steps = <TestStep>[
      MobileRecorderService.createVerifyStep(object),
    ];
    if (textToEnter != null && textToEnter.isNotEmpty) {
      steps.add(MobileRecorderService.createSetTextStep(object, textToEnter));
    } else {
      steps.add(MobileRecorderService.createTapStep(object));
    }
    return steps;
  }
}
