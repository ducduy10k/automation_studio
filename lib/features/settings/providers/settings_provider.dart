import 'package:fluent_ui/fluent_ui.dart';
import 'package:riverpod/riverpod.dart';

/// Provider for application settings.
final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});

class SettingsState {
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.defaultProjectLocation,
    this.defaultPlatform = 'android',
    this.appiumPort = 4723,
  });

  final ThemeMode themeMode;
  final String? defaultProjectLocation;

  /// Default mobile platform used by the Run button when no platform is selected
  /// explicitly for the current run.
  final String defaultPlatform;

  /// Port used to connect to / auto-start the local Appium server.
  final int appiumPort;

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? defaultProjectLocation,
    String? defaultPlatform,
    int? appiumPort,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      defaultProjectLocation: defaultProjectLocation ?? this.defaultProjectLocation,
      defaultPlatform: defaultPlatform ?? this.defaultPlatform,
      appiumPort: appiumPort ?? this.appiumPort,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(const SettingsState());

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void setDefaultProjectLocation(String path) {
    state = state.copyWith(defaultProjectLocation: path);
  }

  void setDefaultPlatform(String platform) {
    state = state.copyWith(defaultPlatform: platform);
  }

  void setAppiumPort(int port) {
    state = state.copyWith(appiumPort: port);
  }
}
