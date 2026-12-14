import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

/// An execution profile that holds global variables for a target environment.
class ExecutionProfile extends Equatable {
  const ExecutionProfile({
    required this.id,
    required this.name,
    this.description,
    this.variables = const {},
  });

  final String id;
  final String name;
  final String? description;
  final Map<String, String> variables;

  factory ExecutionProfile.create({
    required String name,
    String? description,
    Map<String, String> variables = const {},
  }) {
    return ExecutionProfile(
      id: const Uuid().v4(),
      name: name,
      description: description,
      variables: variables,
    );
  }

  ExecutionProfile copyWith({
    String? name,
    String? description,
    Map<String, String>? variables,
  }) {
    return ExecutionProfile(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      variables: variables ?? this.variables,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'variables': variables,
      };

  factory ExecutionProfile.fromJson(Map<String, dynamic> json) => ExecutionProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        variables: (json['variables'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v.toString())) ??
            const {},
      );

  @override
  List<Object?> get props => [id, name, description, variables];
}
