import '../../../engines/web/locator_engine.dart';
import '../models/test_object.dart';

/// Stub for the self-healing locator architecture.
///
/// When a primary locator fails, this service can attempt to rediscover the
/// element using stored properties (text, attributes, role, nearby anchors).
/// For now it exposes the contract and delegates to the fallback chain already
/// implemented in [ObjectRepositoryResolver] and the web keywords.
class SelfHealingService {
  /// Attempts to heal [object] when its locators do not match any element.
  ///
  /// Returns a list of candidate locators ordered by confidence. The first
  /// candidate that matches is used by the engine. A real implementation would
  /// query the DOM for properties stored on the object and score matches.
  Future<List<Locator>> heal(TestObject object, LocatorEngine locatorEngine) async {
    // TODO: implement property-based healing using DOM.querySelectorAll +
    // accessibility tree + visual features.
    return object.locators.map(_toLocator).toList();
  }

  Locator _toLocator(LocatorEntry entry) {
    switch (entry.strategy) {
      case 'xpath':
        return Locator(strategy: LocatorStrategy.xpath, value: entry.value);
      case 'id':
        return Locator(strategy: LocatorStrategy.id, value: entry.value);
      case 'name':
        return Locator(strategy: LocatorStrategy.name, value: entry.value);
      case 'tagName':
        return Locator(strategy: LocatorStrategy.tagName, value: entry.value);
      case 'text':
        return Locator(strategy: LocatorStrategy.text, value: entry.value);
      case 'partialText':
        return Locator(strategy: LocatorStrategy.partialText, value: entry.value);
      case 'ariaRole':
        return Locator(strategy: LocatorStrategy.ariaRole, value: entry.value);
      case 'accessibleName':
        return Locator(strategy: LocatorStrategy.accessibleName, value: entry.value);
      case 'attribute':
        return Locator(strategy: LocatorStrategy.attribute, value: entry.value);
      case 'cssSelector':
      default:
        return Locator(strategy: LocatorStrategy.cssSelector, value: entry.value);
    }
  }
}
