import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

/// A test suite that groups multiple test cases.
class TestSuite extends Equatable {
  const TestSuite({
    required this.id,
    required this.name,
    this.description,
    this.testCaseIds = const [],
    this.profile,
    this.tags = const [],
  });

  final String id;
  final String name;
  final String? description;
  final List<String> testCaseIds;
  final String? profile;
  final List<String> tags;

  factory TestSuite.create({
    required String name,
    String? description,
    List<String> testCaseIds = const [],
    String? profile,
    List<String> tags = const [],
  }) {
    return TestSuite(
      id: const Uuid().v4(),
      name: name,
      description: description,
      testCaseIds: testCaseIds,
      profile: profile,
      tags: tags,
    );
  }

  TestSuite copyWith({
    String? name,
    String? description,
    List<String>? testCaseIds,
    String? profile,
    List<String>? tags,
  }) {
    return TestSuite(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      testCaseIds: testCaseIds ?? this.testCaseIds,
      profile: profile ?? this.profile,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'testCaseIds': testCaseIds,
        'profile': profile,
        'tags': tags,
      };

  factory TestSuite.fromJson(Map<String, dynamic> json) => TestSuite(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        testCaseIds: (json['testCaseIds'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        profile: json['profile'] as String?,
        tags: (json['tags'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
      );

  @override
  List<Object?> get props =>
      [id, name, description, testCaseIds, profile, tags];
}
