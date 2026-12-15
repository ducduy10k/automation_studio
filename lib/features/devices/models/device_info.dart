/// Describes a connected mobile device or emulator.
class DeviceInfo {
  const DeviceInfo({
    required this.id,
    required this.name,
    required this.platform,
    this.version,
    this.isEmulator = false,
  });

  /// Serial number (Android) or UDID (iOS).
  final String id;

  /// Display name reported by ADB or Xcode.
  final String name;

  /// Platform: 'Android' or 'iOS'.
  final String platform;

  /// OS version, if available.
  final String? version;

  /// Runtime session settings, kept separate from execution-profile variables.
  Map<String, Object?> toSessionJson() => {
        'platformName': platform,
        'deviceName': name,
        'udid': id,
        if (version != null && version!.isNotEmpty) 'platformVersion': version,
      };

  /// Whether this is an emulator/simulator.
  final bool isEmulator;
}
