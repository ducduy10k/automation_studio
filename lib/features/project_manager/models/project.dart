import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

/// Represents a test project.
class Project extends Equatable {
  const Project({
    required this.id,
    required this.name,
    required this.path,
    this.description,
    this.platforms = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String path;
  final String? description;
  final List<String> platforms;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Project.create({
    required String name,
    required String path,
    String? description,
    List<String> platforms = const [],
  }) {
    final now = DateTime.now();
    return Project(
      id: const Uuid().v4(),
      name: name,
      path: path,
      description: description,
      platforms: platforms,
      createdAt: now,
      updatedAt: now,
    );
  }

  Project copyWith({
    String? name,
    String? description,
    List<String>? platforms,
    DateTime? updatedAt,
  }) {
    return Project(
      id: id,
      name: name ?? this.name,
      path: path,
      description: description ?? this.description,
      platforms: platforms ?? this.platforms,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'path': path,
        'description': description,
        'platforms': platforms,
        'createdAt': createdAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'] as String,
        name: json['name'] as String,
        path: json['path'] as String,
        description: json['description'] as String?,
        platforms: (json['platforms'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : null,
        updatedAt: json['updatedAt'] != null
            ? DateTime.parse(json['updatedAt'] as String)
            : null,
      );

  @override
  List<Object?> get props =>
      [id, name, path, description, platforms, createdAt, updatedAt];
}

/// Supported automation platforms.
class ProjectPlatforms {
  ProjectPlatforms._();

  static const String web = 'web';
  static const String mobile = 'mobile';
  static const String api = 'api';
  static const String desktop = 'desktop';
  static const String database = 'database';
  static const String performance = 'performance';

  static const List<String> all = [
    web,
    mobile,
    api,
    desktop,
    database,
    performance,
  ];
}
