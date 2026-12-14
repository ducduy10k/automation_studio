import 'dart:async';
import 'dart:isolate';

import 'package:dio/dio.dart';
import 'package:logging/logging.dart' as logging;

import '../../core/errors/failure.dart';
import '../../core/interfaces/automation_engine.dart';
import '../../core/interfaces/execution_context.dart';

/// Result of a performance test iteration.
class PerformanceResult {
  const PerformanceResult({
    required this.totalRequests,
    required this.successfulRequests,
    required this.failedRequests,
    required this.averageResponseTimeMs,
    required this.minResponseTimeMs,
    required this.maxResponseTimeMs,
    required this.requestsPerSecond,
  });

  final int totalRequests;
  final int successfulRequests;
  final int failedRequests;
  final double averageResponseTimeMs;
  final double minResponseTimeMs;
  final double maxResponseTimeMs;
  final double requestsPerSecond;
}

/// Native Dart HTTP load testing engine.
class PerformanceEngine implements AutomationEngine {
  PerformanceEngine();

  final _logger = logging.Logger('PerformanceEngine');
  bool _cancelled = false;

  @override
  String get id => 'performance';

  @override
  String get name => 'Performance Testing Engine';

  @override
  List<String> get supportedPlatforms => const ['web'];

  @override
  Future<void> initialize(ExecutionContext context) async {}

  /// Runs a load test with the given configuration.
  Future<PerformanceResult> runLoadTest({
    required String url,
    required int virtualUsers,
    required Duration duration,
    String method = 'GET',
    Map<String, String>? headers,
    Object? body,
  }) async {
    _cancelled = false;
    final stopwatch = Stopwatch()..start();
    final completer = Completer<PerformanceResult>();
    final receivePort = ReceivePort();

    final args = {
      'url': url,
      'virtualUsers': virtualUsers,
      'durationSeconds': duration.inSeconds,
      'method': method,
      'headers': headers,
      'body': body,
      'sendPort': receivePort.sendPort,
    };

    await Isolate.spawn(_loadTestIsolate, args);

    receivePort.listen((message) {
      if (message is Map<String, dynamic>) {
        stopwatch.stop();
        completer.complete(
          PerformanceResult(
            totalRequests: message['totalRequests'] as int,
            successfulRequests: message['successfulRequests'] as int,
            failedRequests: message['failedRequests'] as int,
            averageResponseTimeMs: message['averageResponseTimeMs'] as double,
            minResponseTimeMs: message['minResponseTimeMs'] as double,
            maxResponseTimeMs: message['maxResponseTimeMs'] as double,
            requestsPerSecond: message['requestsPerSecond'] as double,
          ),
        );
        receivePort.close();
      }
    });

    return completer.future;
  }

  static Future<void> _loadTestIsolate(Map<String, dynamic> args) async {
    final url = args['url'] as String;
    final virtualUsers = args['virtualUsers'] as int;
    final durationSeconds = args['durationSeconds'] as int;
    final method = args['method'] as String;
    final headers = args['headers'] as Map<String, String>?;
    final body = args['body'];
    final sendPort = args['sendPort'] as SendPort;

    final dio = Dio();
    final deadline = DateTime.now().add(Duration(seconds: durationSeconds));

    var totalRequests = 0;
    var successfulRequests = 0;
    var failedRequests = 0;
    final responseTimes = <double>[];

    final futures = <Future<void>>[];
    for (var i = 0; i < virtualUsers; i++) {
      futures.add(() async {
        while (DateTime.now().isBefore(deadline)) {
          final stopwatch = Stopwatch()..start();
          try {
            await dio.request<Object?>(
              url,
              data: body,
              options: Options(
                method: method,
                headers: headers,
              ),
            );
            successfulRequests++;
          } on Exception {
            failedRequests++;
          }
          stopwatch.stop();
          responseTimes.add(stopwatch.elapsedMicroseconds / 1000.0);
          totalRequests++;
        }
      }());
    }

    await Future.wait(futures);

    final average = responseTimes.isEmpty
        ? 0.0
        : responseTimes.reduce((a, b) => a + b) / responseTimes.length;
    final min = responseTimes.isEmpty ? 0.0 : responseTimes.reduce((a, b) => a < b ? a : b);
    final max = responseTimes.isEmpty ? 0.0 : responseTimes.reduce((a, b) => a > b ? a : b);

    sendPort.send({
      'totalRequests': totalRequests,
      'successfulRequests': successfulRequests,
      'failedRequests': failedRequests,
      'averageResponseTimeMs': average,
      'minResponseTimeMs': min,
      'maxResponseTimeMs': max,
      'requestsPerSecond': totalRequests / durationSeconds,
    });
  }

  @override
  Future<Object?> execute(String keywordId, Map<String, Object?> parameters) async {
    throw const AutomationFailure(
      message: 'Performance engine does not support keyword execution directly',
      code: 'NOT_SUPPORTED',
    );
  }

  @override
  Future<void> dispose() async {
    _cancelled = true;
  }

  @override
  Future<EngineCheckResult> checkEnvironment() async {
    return const EngineCheckResult(
      ready: true,
      items: [EngineCheckItem(name: 'Dart Isolates', ready: true)],
    );
  }
}
