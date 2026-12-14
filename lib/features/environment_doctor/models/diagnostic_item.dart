/// Severity of a diagnostic result.
enum DiagnosticStatus {
  ready,
  warning,
  notInstalled,
  misconfigured,
  unsupported,
  treatmentRequired,
}

/// A single environment diagnostic item.
class DiagnosticItem {
  const DiagnosticItem({
    required this.id,
    required this.name,
    required this.status,
    this.message,
    this.remediation,
    this.version,
  });

  final String id;
  final String name;
  final DiagnosticStatus status;
  final String? message;
  final String? remediation;
  final String? version;

  DiagnosticItem copyWith({
    DiagnosticStatus? status,
    String? message,
    String? remediation,
    String? version,
  }) {
    return DiagnosticItem(
      id: id,
      name: name,
      status: status ?? this.status,
      message: message ?? this.message,
      remediation: remediation ?? this.remediation,
      version: version ?? this.version,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiagnosticItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          status == other.status &&
          message == other.message &&
          remediation == other.remediation &&
          version == other.version;

  @override
  int get hashCode => Object.hash(id, name, status, message, remediation, version);
}

/// Result of a full environment diagnostic run.
class DiagnosticReport {
  const DiagnosticReport({required this.items, this.checkedAt});

  final List<DiagnosticItem> items;
  final DateTime? checkedAt;

  bool get isReady => items.every(
        (item) => item.status == DiagnosticStatus.ready,
      );

  List<DiagnosticItem> get issues => items
      .where(
        (item) => item.status != DiagnosticStatus.ready,
      )
      .toList();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiagnosticReport &&
          runtimeType == other.runtimeType &&
          checkedAt == other.checkedAt &&
          _listEquals(items, other.items);

  @override
  int get hashCode => Object.hash(checkedAt, Object.hashAll(items));

  static bool _listEquals<T>(List<T>? a, List<T>? b) {
    if (a == null) return b == null;
    if (b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
