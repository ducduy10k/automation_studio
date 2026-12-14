/// Simple input validators used across the application.
class Validators {
  Validators._();

  /// Returns null if valid, otherwise an error message.
  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  /// Validates that the value is a valid URL.
  static String? url(String? value) {
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return 'Enter a valid URL';
    }
    return null;
  }

  /// Validates that the value is a positive integer.
  static String? positiveInt(String? value) {
    if (value == null || value.isEmpty) return null;
    final number = int.tryParse(value);
    if (number == null || number <= 0) {
      return 'Enter a positive integer';
    }
    return null;
  }

  /// Validates a project name.
  static String? projectName(String? value) {
    final requiredError = required(value);
    if (requiredError != null) return requiredError;
    if (value!.trim().length < 2) {
      return 'Project name must be at least 2 characters';
    }
    return null;
  }
}
