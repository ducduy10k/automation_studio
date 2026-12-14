import 'package:riverpod/riverpod.dart';

import '../services/chrome_for_testing_service.dart';

/// State of the managed WebDriver update flow.
class WebDriverUpdateState {
  const WebDriverUpdateState({
    this.isUpdating = false,
    this.progress = 0,
    this.status = '',
    this.installedVersion,
    this.error,
  });

  final bool isUpdating;
  final int progress; // 0 - 100
  final String status;
  final String? installedVersion;
  final String? error;

  WebDriverUpdateState copyWith({
    bool? isUpdating,
    int? progress,
    String? status,
    String? installedVersion,
    String? error,
  }) {
    return WebDriverUpdateState(
      isUpdating: isUpdating ?? this.isUpdating,
      progress: progress ?? this.progress,
      status: status ?? this.status,
      installedVersion: installedVersion ?? this.installedVersion,
      error: error ?? this.error,
    );
  }
}

final webDriverUpdateProvider =
    StateNotifierProvider<WebDriverUpdateNotifier, WebDriverUpdateState>((ref) {
  return WebDriverUpdateNotifier(ChromeForTestingService());
});

class WebDriverUpdateNotifier extends StateNotifier<WebDriverUpdateState> {
  WebDriverUpdateNotifier(this._service) : super(const WebDriverUpdateState());

  final ChromeForTestingService _service;

  Future<void> checkInstalled() async {
    final installed = await _service.getInstalled();
    if (installed != null) {
      state = state.copyWith(installedVersion: installed.version);
    }
  }

  Future<void> update() async {
    state = state.copyWith(
      isUpdating: true,
      progress: 0,
      status: 'Starting...',
      error: null,
    );
    try {
      final installation = await _service.update(
        onProgress: (percent) {
          state = state.copyWith(progress: percent);
        },
        onStatus: (message) {
          state = state.copyWith(status: message);
        },
      );
      state = state.copyWith(
        isUpdating: false,
        installedVersion: installation.version,
        status: 'Installed Chrome ${installation.version}',
      );
    } on Exception catch (e, stackTrace) {
      state = state.copyWith(
        isUpdating: false,
        error: e.toString(),
        status: 'Failed',
      );
      // Re-throw so callers can log if needed.
      Error.throwWithStackTrace(e, stackTrace);
    }
  }
}
