import 'package:uuid/uuid.dart';

import '../../../core/interfaces/test_case.dart';
import '../../object_repository/models/test_object.dart';
import 'web_inspector_service.dart';

/// Converts captured web elements into Object Repository entries and test steps.
class WebRecorderService {
  WebRecorderService._();

  /// Generates a [TestObject] from a captured element.
  static TestObject createObject(
    CapturedElement element, {
    required String name,
    String folderPath = 'Web',
  }) {
    final locators = <LocatorEntry>[];
    if (element.cssSelector != null && element.cssSelector!.isNotEmpty) {
      locators.add(
        LocatorEntry(
          strategy: 'cssSelector',
          value: element.cssSelector!,
          priority: 1,
        ),
      );
    }
    if (element.xpath != null && element.xpath!.isNotEmpty) {
      locators.add(
        LocatorEntry(
          strategy: 'xpath',
          value: element.xpath!,
          priority: 0,
        ),
      );
    }
    if (element.attributes.containsKey('id')) {
      locators.add(
        LocatorEntry(
          strategy: 'id',
          value: '#${element.attributes['id']}',
          priority: 2,
        ),
      );
    }

    return TestObject.create(
      name: name,
      type: TestObjectType.web,
      folderPath: folderPath,
      locators: locators,
      properties: element.attributes,
      description: 'Captured ${element.nodeName}${element.text != null ? ': ${element.text}' : ''}',
    );
  }

  /// Creates a [TestStep] that clicks on the captured element.
  static TestStep createClickStep(TestObject object) {
    return TestStep(
      id: const Uuid().v4(),
      keywordId: 'web.click',
      objectId: object.id,
      parameters: {
        'locator': object.primaryLocator?.value ?? '',
        'strategy': object.primaryLocator?.strategy ?? 'cssSelector',
      },
      comment: 'Click on ${object.name}',
    );
  }

  /// Creates a [TestStep] that sets text on the captured element.
  static TestStep createSetTextStep(TestObject object, String text) {
    return TestStep(
      id: const Uuid().v4(),
      keywordId: 'web.setText',
      objectId: object.id,
      parameters: {
        'locator': object.primaryLocator?.value ?? '',
        'strategy': object.primaryLocator?.strategy ?? 'cssSelector',
        'text': text,
      },
      comment: 'Enter "$text" into ${object.name}',
    );
  }

  /// Creates a [TestStep] that verifies the element is present.
  static TestStep createVerifyStep(TestObject object) {
    return TestStep(
      id: const Uuid().v4(),
      keywordId: 'web.verifyElementPresent',
      objectId: object.id,
      parameters: {
        'locator': object.primaryLocator?.value ?? '',
        'strategy': object.primaryLocator?.strategy ?? 'cssSelector',
      },
      comment: 'Verify ${object.name} is present',
    );
  }
}
