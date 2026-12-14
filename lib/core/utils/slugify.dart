/// Converts a human-readable name into a filesystem-safe slug.
///
/// Example: "Login Test Case" -> "login_test_case"
String slugify(String name) {
  final slug = name
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[^a-z0-9\s]+'), '')
      .replaceAll(RegExp(r'\s+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '')
      .replaceAll(RegExp(r'_+'), '_');
  return slug.isEmpty ? 'test_case' : slug;
}
