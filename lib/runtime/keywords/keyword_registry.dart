import '../../core/interfaces/keyword.dart';
import '../../engines/api/api_keywords.dart';
import '../../engines/control/control_keywords.dart';
import '../../engines/mobile/mobile_keywords.dart';
import '../../engines/web/web_keywords.dart';

/// Central registry for all automation keywords.
class KeywordRegistry {
  KeywordRegistry._();

  static final Map<String, Keyword> _keywords = {};

  /// Registers the built-in keyword sets.
  static void initialize() {
    _keywords
      ..addAll(webKeywords)
      ..addAll(mobileKeywords)
      ..addAll(apiKeywords)
      ..addAll(controlKeywords);
  }

  /// Registers a custom keyword.
  static void register(Keyword keyword) {
    _keywords[keyword.id] = keyword;
  }

  /// Unregisters a keyword by id.
  static void unregister(String id) {
    _keywords.remove(id);
  }

  /// Retrieves a keyword by its unique ID.
  static Keyword? get(String id) => _keywords[id];

  /// Returns all registered keywords.
  static List<Keyword> get all => List.unmodifiable(_keywords.values);

  /// Returns keywords filtered by category prefix.
  static List<Keyword> byCategory(String category) {
    return _keywords.values
        .where((k) => k.category == category)
        .toList();
  }

  /// Returns all distinct categories.
  static List<String> get categories {
    return _keywords.values.map((k) => k.category).toSet().toList();
  }
}
