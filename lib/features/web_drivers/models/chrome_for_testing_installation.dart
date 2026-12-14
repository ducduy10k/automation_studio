/// Metadata for a downloaded Chrome for Testing + ChromeDriver installation.
class ChromeForTestingInstallation {
  const ChromeForTestingInstallation({
    required this.version,
    required this.platform,
    required this.chromeExecutable,
    required this.chromedriverExecutable,
    required this.downloadedAt,
  });

  final String version;
  final String platform;
  final String chromeExecutable;
  final String chromedriverExecutable;
  final DateTime downloadedAt;

  Map<String, dynamic> toJson() => {
        'version': version,
        'platform': platform,
        'chromeExecutable': chromeExecutable,
        'chromedriverExecutable': chromedriverExecutable,
        'downloadedAt': downloadedAt.toIso8601String(),
      };

  factory ChromeForTestingInstallation.fromJson(Map<String, dynamic> json) {
    return ChromeForTestingInstallation(
      version: json['version'] as String,
      platform: json['platform'] as String,
      chromeExecutable: json['chromeExecutable'] as String,
      chromedriverExecutable: json['chromedriverExecutable'] as String,
      downloadedAt: DateTime.parse(json['downloadedAt'] as String),
    );
  }
}
