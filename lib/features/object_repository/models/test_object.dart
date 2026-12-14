import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

/// Supported object types in the Object Repository.
enum TestObjectType { web, mobile, desktop, api }

/// A single locator strategy and value.
class LocatorEntry extends Equatable {
  const LocatorEntry({
    required this.strategy,
    required this.value,
    this.priority = 0,
  });

  final String strategy;
  final String value;
  final int priority;

  LocatorEntry copyWith({
    String? strategy,
    String? value,
    int? priority,
  }) {
    return LocatorEntry(
      strategy: strategy ?? this.strategy,
      value: value ?? this.value,
      priority: priority ?? this.priority,
    );
  }

  Map<String, dynamic> toJson() => {
        'strategy': strategy,
        'value': value,
        'priority': priority,
      };

  factory LocatorEntry.fromJson(Map<String, dynamic> json) => LocatorEntry(
        strategy: json['strategy'] as String,
        value: json['value'] as String,
        priority: (json['priority'] as int?) ?? 0,
      );

  @override
  List<Object?> get props => [strategy, value, priority];
}

/// A test object stored in the Object Repository.
class TestObject extends Equatable {
  const TestObject({
    required this.id,
    required this.name,
    required this.type,
    this.folderPath = '',
    this.locators = const [],
    this.properties = const {},
    this.description,
    this.screenshotPath,
  });

  final String id;
  final String name;
  final TestObjectType type;
  final String folderPath;
  final List<LocatorEntry> locators;
  final Map<String, String> properties;
  final String? description;
  final String? screenshotPath;

  factory TestObject.create({
    required String name,
    required TestObjectType type,
    String folderPath = '',
    List<LocatorEntry> locators = const [],
    Map<String, String> properties = const {},
    String? description,
  }) {
    return TestObject(
      id: const Uuid().v4(),
      name: name,
      type: type,
      folderPath: folderPath,
      locators: locators,
      properties: properties,
      description: description,
    );
  }

  TestObject copyWith({
    String? name,
    TestObjectType? type,
    String? folderPath,
    List<LocatorEntry>? locators,
    Map<String, String>? properties,
    String? description,
    String? screenshotPath,
  }) {
    return TestObject(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      folderPath: folderPath ?? this.folderPath,
      locators: locators ?? this.locators,
      properties: properties ?? this.properties,
      description: description ?? this.description,
      screenshotPath: screenshotPath ?? this.screenshotPath,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'folderPath': folderPath,
        'locators': locators.map((l) => l.toJson()).toList(),
        'properties': properties,
        'description': description,
        'screenshotPath': screenshotPath,
      };

  factory TestObject.fromJson(Map<String, dynamic> json) => TestObject(
        id: json['id'] as String,
        name: json['name'] as String,
        type: TestObjectType.values.byName(json['type'] as String),
        folderPath: (json['folderPath'] as String?) ?? '',
        locators: (json['locators'] as List<dynamic>?)
                ?.map((e) => LocatorEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        properties: (json['properties'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v as String)) ??
            const {},
        description: json['description'] as String?,
        screenshotPath: json['screenshotPath'] as String?,
      );

  /// Returns the primary locator (highest priority) or null.
  LocatorEntry? get primaryLocator {
    if (locators.isEmpty) return null;
    final sorted = List<LocatorEntry>.from(locators)
      ..sort((a, b) => b.priority.compareTo(a.priority));
    return sorted.first;
  }

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        folderPath,
        locators,
        properties,
        description,
        screenshotPath,
      ];
}
