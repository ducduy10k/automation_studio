import 'dart:async';
import 'dart:convert';

import 'package:logging/logging.dart' as logging;
import 'package:web_socket_channel/web_socket_channel.dart';

import 'models/cdp_message.dart';

/// Exception thrown when the CDP client encounters an error.
class CdpException implements Exception {
  const CdpException(this.message, {this.error});

  final String message;
  final CdpError? error;

  @override
  String toString() => 'CdpException: $message${error != null ? ' ($error)' : ''}';
}

/// A client for the Chrome DevTools Protocol over WebSocket.
class CdpClient {
  CdpClient({this.defaultTimeout = const Duration(seconds: 10)});

  final _logger = logging.Logger('CdpClient');
  final Duration defaultTimeout;

  WebSocketChannel? _channel;
  int _commandId = 0;
  final _pendingCommands = <int, Completer<CdpMessage>>{};
  final _eventControllers = <String, StreamController<CdpMessage>>{};
  final _globalEventController = StreamController<CdpMessage>.broadcast();

  bool get isConnected => _channel != null;

  /// Connects to a CDP WebSocket endpoint.
  Future<void> connect(String wsUrl) async {
    if (_channel != null) {
      throw const CdpException('Already connected');
    }

    _logger.info('Connecting to CDP endpoint: $wsUrl');
    try {
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );
      // Wait a short moment for the connection to establish.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      _logger.info('Connected to CDP endpoint');
    } on Exception catch (e) {
      throw CdpException('Failed to connect to CDP: $e');
    }
  }

  /// Disconnects from the CDP endpoint and cleans up resources.
  Future<void> disconnect() async {
    _logger.info('Disconnecting from CDP endpoint');
    for (final completer in _pendingCommands.values) {
      if (!completer.isCompleted) {
        completer.completeError(const CdpException('Connection closed'));
      }
    }
    _pendingCommands.clear();

    for (final controller in _eventControllers.values) {
      await controller.close();
    }
    _eventControllers.clear();

    await _globalEventController.close();
    await _channel?.sink.close();
    _channel = null;
  }

  /// Sends a CDP command and waits for its response.
  Future<CdpMessage> send(
    String method, {
    Map<String, dynamic>? params,
    Duration? timeout,
  }) async {
    final channel = _channel;
    if (channel == null) {
      throw const CdpException('Not connected');
    }

    final id = ++_commandId;
    final message = CdpMessage.command(id: id, method: method, params: params);
    final completer = Completer<CdpMessage>();
    _pendingCommands[id] = completer;

    final payload = jsonEncode(message.toJson());
    _logger.fine('CDP send [$id]: $method');
    channel.sink.add(payload);

    try {
      final response = await completer.future.timeout(
        timeout ?? defaultTimeout,
        onTimeout: () {
          _pendingCommands.remove(id);
          throw CdpException('Command $method timed out');
        },
      );

      if (response.error != null) {
        throw CdpException(
          'Command $method failed',
          error: response.error,
        );
      }

      return response;
    } on CdpException {
      rethrow;
    } on Exception catch (e) {
      throw CdpException('Command $method failed: $e');
    }
  }

  /// Returns a stream of CDP events for the given method name.
  Stream<CdpMessage> onEvent(String method) {
    return _eventControllers.putIfAbsent(
      method,
      () => StreamController<CdpMessage>.broadcast(),
    ).stream;
  }

  /// Returns a stream of all CDP events.
  Stream<CdpMessage> get allEvents => _globalEventController.stream;

  void _onMessage(dynamic data) {
    final json = jsonDecode(data as String) as Map<String, dynamic>;
    final message = CdpMessage.fromJson(json);

    if (message.isResponse) {
      final id = message.id!;
      final completer = _pendingCommands.remove(id);
      if (completer != null && !completer.isCompleted) {
        completer.complete(message);
      }
    } else if (message.isEvent) {
      _logger.finest('CDP event: ${message.method}');
      _globalEventController.add(message);
      final controller = _eventControllers[message.method];
      if (controller != null && !controller.isClosed) {
        controller.add(message);
      }
    }
  }

  void _onError(Object error) {
    _logger.severe('CDP connection error: $error');
    for (final completer in _pendingCommands.values) {
      if (!completer.isCompleted) {
        completer.completeError(CdpException('Connection error: $error'));
      }
    }
    _pendingCommands.clear();
  }

  void _onDone() {
    _logger.info('CDP connection closed');
    for (final completer in _pendingCommands.values) {
      if (!completer.isCompleted) {
        completer.completeError(const CdpException('Connection closed'));
      }
    }
    _pendingCommands.clear();
    _channel = null;
  }
}
