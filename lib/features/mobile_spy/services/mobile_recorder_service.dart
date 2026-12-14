import 'package:uuid/uuid.dart';

import '../../../core/interfaces/test_case.dart';
import '../../object_repository/models/test_object.dart';
import 'mobile_inspector_service.dart';

/// Converts captured mobile elements into Object Repository entries and test steps.
class MobileRecorderService {
  MobileRecorderService._();

  /// Generates a [TestObject] from a captured mobile node.
  static TestObject createObject(
    MobileNode node, {
    required String name,
    String folderPath = 'Mobile',
  }) {
    final locators = <LocatorEntry>[];
    final resourceId = node.attributes['resource-id'];
    if (resourceId != null && resourceId.isNotEmpty) {
      locators.add(
        LocatorEntry(strategy: 'id', value: resourceId, priority: 2),
      );
    }
    final contentDesc = node.attributes['content-desc'];
    if (contentDesc != null && contentDesc.isNotEmpty) {
      locators.add(
        LocatorEntry(
          strategy: 'accessibility id',
          value: contentDesc,
          priority: 1,
        ),
      );
    }
    final text = node.attributes['text'];
    if (text != null && text.isNotEmpty) {
      locators.add(
        LocatorEntry(
          strategy: 'xpath',
          value: '//*[@text="$text"]',
          priority: 0,
        ),
      );
    }

    return TestObject.create(
      name: name,
      type: TestObjectType.mobile,
      folderPath: folderPath,
      locators: locators,
      properties: node.attributes,
      description: 'Captured ${node.tag}${node.text != null ? ': ${node.text}' : ''}',
    );
  }

  /// Creates a [TestStep] that taps on the captured element.
  static TestStep createTapStep(TestObject object) {
    return TestStep(
      id: const Uuid().v4(),
      keywordId: 'mobile.tap',
      objectId: object.id,
      parameters: {
        'locator': object.primaryLocator?.value ?? '',
        'strategy': object.primaryLocator?.strategy ?? 'accessibility id',
      },
      comment: 'Tap on ${object.name}',
    );
  }

  /// Creates a [TestStep] that sets text on the captured element.
  static TestStep createSetTextStep(TestObject object, String text) {
    return TestStep(
      id: const Uuid().v4(),
      keywordId: 'mobile.setText',
      objectId: object.id,
      parameters: {
        'locator': object.primaryLocator?.value ?? '',
        'strategy': object.primaryLocator?.strategy ?? 'accessibility id',
        'text': text,
      },
      comment: 'Enter "$text" into ${object.name}',
    );
  }

  /// Creates a [TestStep] that verifies the element is present.
  static TestStep createVerifyStep(TestObject object) {
    return TestStep(
      id: const Uuid().v4(),
      keywordId: 'mobile.verifyElementPresent',
      objectId: object.id,
      parameters: {
        'locator': object.primaryLocator?.value ?? '',
        'strategy': object.primaryLocator?.strategy ?? 'accessibility id',
      },
      comment: 'Verify ${object.name} is present',
    );
  }
}
