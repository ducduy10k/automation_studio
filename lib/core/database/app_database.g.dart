// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $RecentProjectsTable extends RecentProjects
    with TableInfo<$RecentProjectsTable, RecentProject> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecentProjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
      'path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _platformsMeta =
      const VerificationMeta('platforms');
  @override
  late final GeneratedColumn<String> platforms = GeneratedColumn<String>(
      'platforms', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _openedAtMeta =
      const VerificationMeta('openedAt');
  @override
  late final GeneratedColumn<DateTime> openedAt = GeneratedColumn<DateTime>(
      'opened_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, path, description, platforms, openedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recent_projects';
  @override
  VerificationContext validateIntegrity(Insertable<RecentProject> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
          _pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('platforms')) {
      context.handle(_platformsMeta,
          platforms.isAcceptableOrUnknown(data['platforms']!, _platformsMeta));
    }
    if (data.containsKey('opened_at')) {
      context.handle(_openedAtMeta,
          openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {path};
  @override
  RecentProject map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecentProject(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      path: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      platforms: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}platforms']),
      openedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}opened_at'])!,
    );
  }

  @override
  $RecentProjectsTable createAlias(String alias) {
    return $RecentProjectsTable(attachedDatabase, alias);
  }
}

class RecentProject extends DataClass implements Insertable<RecentProject> {
  final String id;
  final String name;
  final String path;
  final String? description;
  final String? platforms;
  final DateTime openedAt;
  const RecentProject(
      {required this.id,
      required this.name,
      required this.path,
      this.description,
      this.platforms,
      required this.openedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['path'] = Variable<String>(path);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || platforms != null) {
      map['platforms'] = Variable<String>(platforms);
    }
    map['opened_at'] = Variable<DateTime>(openedAt);
    return map;
  }

  RecentProjectsCompanion toCompanion(bool nullToAbsent) {
    return RecentProjectsCompanion(
      id: Value(id),
      name: Value(name),
      path: Value(path),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      platforms: platforms == null && nullToAbsent
          ? const Value.absent()
          : Value(platforms),
      openedAt: Value(openedAt),
    );
  }

  factory RecentProject.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecentProject(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      path: serializer.fromJson<String>(json['path']),
      description: serializer.fromJson<String?>(json['description']),
      platforms: serializer.fromJson<String?>(json['platforms']),
      openedAt: serializer.fromJson<DateTime>(json['openedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'path': serializer.toJson<String>(path),
      'description': serializer.toJson<String?>(description),
      'platforms': serializer.toJson<String?>(platforms),
      'openedAt': serializer.toJson<DateTime>(openedAt),
    };
  }

  RecentProject copyWith(
          {String? id,
          String? name,
          String? path,
          Value<String?> description = const Value.absent(),
          Value<String?> platforms = const Value.absent(),
          DateTime? openedAt}) =>
      RecentProject(
        id: id ?? this.id,
        name: name ?? this.name,
        path: path ?? this.path,
        description: description.present ? description.value : this.description,
        platforms: platforms.present ? platforms.value : this.platforms,
        openedAt: openedAt ?? this.openedAt,
      );
  RecentProject copyWithCompanion(RecentProjectsCompanion data) {
    return RecentProject(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      path: data.path.present ? data.path.value : this.path,
      description:
          data.description.present ? data.description.value : this.description,
      platforms: data.platforms.present ? data.platforms.value : this.platforms,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecentProject(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('path: $path, ')
          ..write('description: $description, ')
          ..write('platforms: $platforms, ')
          ..write('openedAt: $openedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, path, description, platforms, openedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecentProject &&
          other.id == this.id &&
          other.name == this.name &&
          other.path == this.path &&
          other.description == this.description &&
          other.platforms == this.platforms &&
          other.openedAt == this.openedAt);
}

class RecentProjectsCompanion extends UpdateCompanion<RecentProject> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> path;
  final Value<String?> description;
  final Value<String?> platforms;
  final Value<DateTime> openedAt;
  final Value<int> rowid;
  const RecentProjectsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.path = const Value.absent(),
    this.description = const Value.absent(),
    this.platforms = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecentProjectsCompanion.insert({
    required String id,
    required String name,
    required String path,
    this.description = const Value.absent(),
    this.platforms = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        path = Value(path);
  static Insertable<RecentProject> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? path,
    Expression<String>? description,
    Expression<String>? platforms,
    Expression<DateTime>? openedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (path != null) 'path': path,
      if (description != null) 'description': description,
      if (platforms != null) 'platforms': platforms,
      if (openedAt != null) 'opened_at': openedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecentProjectsCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String>? path,
      Value<String?>? description,
      Value<String?>? platforms,
      Value<DateTime>? openedAt,
      Value<int>? rowid}) {
    return RecentProjectsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      path: path ?? this.path,
      description: description ?? this.description,
      platforms: platforms ?? this.platforms,
      openedAt: openedAt ?? this.openedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (platforms.present) {
      map['platforms'] = Variable<String>(platforms.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<DateTime>(openedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecentProjectsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('path: $path, ')
          ..write('description: $description, ')
          ..write('platforms: $platforms, ')
          ..write('openedAt: $openedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PreferencesTable extends Preferences
    with TableInfo<$PreferencesTable, Preference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'preferences';
  @override
  VerificationContext validateIntegrity(Insertable<Preference> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  Preference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Preference(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $PreferencesTable createAlias(String alias) {
    return $PreferencesTable(attachedDatabase, alias);
  }
}

class Preference extends DataClass implements Insertable<Preference> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const Preference(
      {required this.key, required this.value, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PreferencesCompanion toCompanion(bool nullToAbsent) {
    return PreferencesCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory Preference.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Preference(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Preference copyWith({String? key, String? value, DateTime? updatedAt}) =>
      Preference(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  Preference copyWithCompanion(PreferencesCompanion data) {
    return Preference(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Preference(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Preference &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class PreferencesCompanion extends UpdateCompanion<Preference> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PreferencesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PreferencesCompanion.insert({
    required String key,
    required String value,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<Preference> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PreferencesCompanion copyWith(
      {Value<String>? key,
      Value<String>? value,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return PreferencesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PreferencesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExecutionHistoryTable extends ExecutionHistory
    with TableInfo<$ExecutionHistoryTable, ExecutionHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExecutionHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<String> runId = GeneratedColumn<String>(
      'run_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _projectIdMeta =
      const VerificationMeta('projectId');
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
      'project_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _testCaseIdMeta =
      const VerificationMeta('testCaseId');
  @override
  late final GeneratedColumn<String> testCaseId = GeneratedColumn<String>(
      'test_case_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _testSuiteIdMeta =
      const VerificationMeta('testSuiteId');
  @override
  late final GeneratedColumn<String> testSuiteId = GeneratedColumn<String>(
      'test_suite_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
      'started_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _finishedAtMeta =
      const VerificationMeta('finishedAt');
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
      'finished_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _durationMsMeta =
      const VerificationMeta('durationMs');
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
      'duration_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _reportPathMeta =
      const VerificationMeta('reportPath');
  @override
  late final GeneratedColumn<String> reportPath = GeneratedColumn<String>(
      'report_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        runId,
        projectId,
        testCaseId,
        testSuiteId,
        status,
        startedAt,
        finishedAt,
        durationMs,
        reportPath
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'execution_history';
  @override
  VerificationContext validateIntegrity(
      Insertable<ExecutionHistoryData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('run_id')) {
      context.handle(
          _runIdMeta, runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta));
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(_projectIdMeta,
          projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta));
    }
    if (data.containsKey('test_case_id')) {
      context.handle(
          _testCaseIdMeta,
          testCaseId.isAcceptableOrUnknown(
              data['test_case_id']!, _testCaseIdMeta));
    }
    if (data.containsKey('test_suite_id')) {
      context.handle(
          _testSuiteIdMeta,
          testSuiteId.isAcceptableOrUnknown(
              data['test_suite_id']!, _testSuiteIdMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
          _finishedAtMeta,
          finishedAt.isAcceptableOrUnknown(
              data['finished_at']!, _finishedAtMeta));
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
          _durationMsMeta,
          durationMs.isAcceptableOrUnknown(
              data['duration_ms']!, _durationMsMeta));
    }
    if (data.containsKey('report_path')) {
      context.handle(
          _reportPathMeta,
          reportPath.isAcceptableOrUnknown(
              data['report_path']!, _reportPathMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {runId};
  @override
  ExecutionHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExecutionHistoryData(
      runId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}run_id'])!,
      projectId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}project_id']),
      testCaseId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}test_case_id']),
      testSuiteId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}test_suite_id']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}started_at'])!,
      finishedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}finished_at']),
      durationMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_ms']),
      reportPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}report_path']),
    );
  }

  @override
  $ExecutionHistoryTable createAlias(String alias) {
    return $ExecutionHistoryTable(attachedDatabase, alias);
  }
}

class ExecutionHistoryData extends DataClass
    implements Insertable<ExecutionHistoryData> {
  final String runId;
  final String? projectId;
  final String? testCaseId;
  final String? testSuiteId;
  final String status;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final int? durationMs;
  final String? reportPath;
  const ExecutionHistoryData(
      {required this.runId,
      this.projectId,
      this.testCaseId,
      this.testSuiteId,
      required this.status,
      required this.startedAt,
      this.finishedAt,
      this.durationMs,
      this.reportPath});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['run_id'] = Variable<String>(runId);
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    if (!nullToAbsent || testCaseId != null) {
      map['test_case_id'] = Variable<String>(testCaseId);
    }
    if (!nullToAbsent || testSuiteId != null) {
      map['test_suite_id'] = Variable<String>(testSuiteId);
    }
    map['status'] = Variable<String>(status);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    if (!nullToAbsent || reportPath != null) {
      map['report_path'] = Variable<String>(reportPath);
    }
    return map;
  }

  ExecutionHistoryCompanion toCompanion(bool nullToAbsent) {
    return ExecutionHistoryCompanion(
      runId: Value(runId),
      projectId: projectId == null && nullToAbsent
          ? const Value.absent()
          : Value(projectId),
      testCaseId: testCaseId == null && nullToAbsent
          ? const Value.absent()
          : Value(testCaseId),
      testSuiteId: testSuiteId == null && nullToAbsent
          ? const Value.absent()
          : Value(testSuiteId),
      status: Value(status),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      reportPath: reportPath == null && nullToAbsent
          ? const Value.absent()
          : Value(reportPath),
    );
  }

  factory ExecutionHistoryData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExecutionHistoryData(
      runId: serializer.fromJson<String>(json['runId']),
      projectId: serializer.fromJson<String?>(json['projectId']),
      testCaseId: serializer.fromJson<String?>(json['testCaseId']),
      testSuiteId: serializer.fromJson<String?>(json['testSuiteId']),
      status: serializer.fromJson<String>(json['status']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      reportPath: serializer.fromJson<String?>(json['reportPath']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'runId': serializer.toJson<String>(runId),
      'projectId': serializer.toJson<String?>(projectId),
      'testCaseId': serializer.toJson<String?>(testCaseId),
      'testSuiteId': serializer.toJson<String?>(testSuiteId),
      'status': serializer.toJson<String>(status),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'durationMs': serializer.toJson<int?>(durationMs),
      'reportPath': serializer.toJson<String?>(reportPath),
    };
  }

  ExecutionHistoryData copyWith(
          {String? runId,
          Value<String?> projectId = const Value.absent(),
          Value<String?> testCaseId = const Value.absent(),
          Value<String?> testSuiteId = const Value.absent(),
          String? status,
          DateTime? startedAt,
          Value<DateTime?> finishedAt = const Value.absent(),
          Value<int?> durationMs = const Value.absent(),
          Value<String?> reportPath = const Value.absent()}) =>
      ExecutionHistoryData(
        runId: runId ?? this.runId,
        projectId: projectId.present ? projectId.value : this.projectId,
        testCaseId: testCaseId.present ? testCaseId.value : this.testCaseId,
        testSuiteId: testSuiteId.present ? testSuiteId.value : this.testSuiteId,
        status: status ?? this.status,
        startedAt: startedAt ?? this.startedAt,
        finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
        durationMs: durationMs.present ? durationMs.value : this.durationMs,
        reportPath: reportPath.present ? reportPath.value : this.reportPath,
      );
  ExecutionHistoryData copyWithCompanion(ExecutionHistoryCompanion data) {
    return ExecutionHistoryData(
      runId: data.runId.present ? data.runId.value : this.runId,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      testCaseId:
          data.testCaseId.present ? data.testCaseId.value : this.testCaseId,
      testSuiteId:
          data.testSuiteId.present ? data.testSuiteId.value : this.testSuiteId,
      status: data.status.present ? data.status.value : this.status,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt:
          data.finishedAt.present ? data.finishedAt.value : this.finishedAt,
      durationMs:
          data.durationMs.present ? data.durationMs.value : this.durationMs,
      reportPath:
          data.reportPath.present ? data.reportPath.value : this.reportPath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExecutionHistoryData(')
          ..write('runId: $runId, ')
          ..write('projectId: $projectId, ')
          ..write('testCaseId: $testCaseId, ')
          ..write('testSuiteId: $testSuiteId, ')
          ..write('status: $status, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('durationMs: $durationMs, ')
          ..write('reportPath: $reportPath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(runId, projectId, testCaseId, testSuiteId,
      status, startedAt, finishedAt, durationMs, reportPath);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExecutionHistoryData &&
          other.runId == this.runId &&
          other.projectId == this.projectId &&
          other.testCaseId == this.testCaseId &&
          other.testSuiteId == this.testSuiteId &&
          other.status == this.status &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.durationMs == this.durationMs &&
          other.reportPath == this.reportPath);
}

class ExecutionHistoryCompanion extends UpdateCompanion<ExecutionHistoryData> {
  final Value<String> runId;
  final Value<String?> projectId;
  final Value<String?> testCaseId;
  final Value<String?> testSuiteId;
  final Value<String> status;
  final Value<DateTime> startedAt;
  final Value<DateTime?> finishedAt;
  final Value<int?> durationMs;
  final Value<String?> reportPath;
  final Value<int> rowid;
  const ExecutionHistoryCompanion({
    this.runId = const Value.absent(),
    this.projectId = const Value.absent(),
    this.testCaseId = const Value.absent(),
    this.testSuiteId = const Value.absent(),
    this.status = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.reportPath = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExecutionHistoryCompanion.insert({
    required String runId,
    this.projectId = const Value.absent(),
    this.testCaseId = const Value.absent(),
    this.testSuiteId = const Value.absent(),
    required String status,
    required DateTime startedAt,
    this.finishedAt = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.reportPath = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : runId = Value(runId),
        status = Value(status),
        startedAt = Value(startedAt);
  static Insertable<ExecutionHistoryData> custom({
    Expression<String>? runId,
    Expression<String>? projectId,
    Expression<String>? testCaseId,
    Expression<String>? testSuiteId,
    Expression<String>? status,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? finishedAt,
    Expression<int>? durationMs,
    Expression<String>? reportPath,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (runId != null) 'run_id': runId,
      if (projectId != null) 'project_id': projectId,
      if (testCaseId != null) 'test_case_id': testCaseId,
      if (testSuiteId != null) 'test_suite_id': testSuiteId,
      if (status != null) 'status': status,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (durationMs != null) 'duration_ms': durationMs,
      if (reportPath != null) 'report_path': reportPath,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExecutionHistoryCompanion copyWith(
      {Value<String>? runId,
      Value<String?>? projectId,
      Value<String?>? testCaseId,
      Value<String?>? testSuiteId,
      Value<String>? status,
      Value<DateTime>? startedAt,
      Value<DateTime?>? finishedAt,
      Value<int?>? durationMs,
      Value<String?>? reportPath,
      Value<int>? rowid}) {
    return ExecutionHistoryCompanion(
      runId: runId ?? this.runId,
      projectId: projectId ?? this.projectId,
      testCaseId: testCaseId ?? this.testCaseId,
      testSuiteId: testSuiteId ?? this.testSuiteId,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      durationMs: durationMs ?? this.durationMs,
      reportPath: reportPath ?? this.reportPath,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (runId.present) {
      map['run_id'] = Variable<String>(runId.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (testCaseId.present) {
      map['test_case_id'] = Variable<String>(testCaseId.value);
    }
    if (testSuiteId.present) {
      map['test_suite_id'] = Variable<String>(testSuiteId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (reportPath.present) {
      map['report_path'] = Variable<String>(reportPath.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExecutionHistoryCompanion(')
          ..write('runId: $runId, ')
          ..write('projectId: $projectId, ')
          ..write('testCaseId: $testCaseId, ')
          ..write('testSuiteId: $testSuiteId, ')
          ..write('status: $status, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('durationMs: $durationMs, ')
          ..write('reportPath: $reportPath, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $RecentProjectsTable recentProjects = $RecentProjectsTable(this);
  late final $PreferencesTable preferences = $PreferencesTable(this);
  late final $ExecutionHistoryTable executionHistory =
      $ExecutionHistoryTable(this);
  late final ProjectDao projectDao = ProjectDao(this as AppDatabase);
  late final PreferenceDao preferenceDao = PreferenceDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [recentProjects, preferences, executionHistory];
}

typedef $$RecentProjectsTableCreateCompanionBuilder = RecentProjectsCompanion
    Function({
  required String id,
  required String name,
  required String path,
  Value<String?> description,
  Value<String?> platforms,
  Value<DateTime> openedAt,
  Value<int> rowid,
});
typedef $$RecentProjectsTableUpdateCompanionBuilder = RecentProjectsCompanion
    Function({
  Value<String> id,
  Value<String> name,
  Value<String> path,
  Value<String?> description,
  Value<String?> platforms,
  Value<DateTime> openedAt,
  Value<int> rowid,
});

class $$RecentProjectsTableFilterComposer
    extends Composer<_$AppDatabase, $RecentProjectsTable> {
  $$RecentProjectsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get platforms => $composableBuilder(
      column: $table.platforms, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get openedAt => $composableBuilder(
      column: $table.openedAt, builder: (column) => ColumnFilters(column));
}

class $$RecentProjectsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecentProjectsTable> {
  $$RecentProjectsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get platforms => $composableBuilder(
      column: $table.platforms, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get openedAt => $composableBuilder(
      column: $table.openedAt, builder: (column) => ColumnOrderings(column));
}

class $$RecentProjectsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecentProjectsTable> {
  $$RecentProjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get platforms =>
      $composableBuilder(column: $table.platforms, builder: (column) => column);

  GeneratedColumn<DateTime> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);
}

class $$RecentProjectsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RecentProjectsTable,
    RecentProject,
    $$RecentProjectsTableFilterComposer,
    $$RecentProjectsTableOrderingComposer,
    $$RecentProjectsTableAnnotationComposer,
    $$RecentProjectsTableCreateCompanionBuilder,
    $$RecentProjectsTableUpdateCompanionBuilder,
    (
      RecentProject,
      BaseReferences<_$AppDatabase, $RecentProjectsTable, RecentProject>
    ),
    RecentProject,
    PrefetchHooks Function()> {
  $$RecentProjectsTableTableManager(
      _$AppDatabase db, $RecentProjectsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecentProjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecentProjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecentProjectsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> path = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String?> platforms = const Value.absent(),
            Value<DateTime> openedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RecentProjectsCompanion(
            id: id,
            name: name,
            path: path,
            description: description,
            platforms: platforms,
            openedAt: openedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            required String path,
            Value<String?> description = const Value.absent(),
            Value<String?> platforms = const Value.absent(),
            Value<DateTime> openedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RecentProjectsCompanion.insert(
            id: id,
            name: name,
            path: path,
            description: description,
            platforms: platforms,
            openedAt: openedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$RecentProjectsTable, RecentProject>(table),
                    BaseReferences<_$AppDatabase, $RecentProjectsTable,
                        RecentProject>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$RecentProjectsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RecentProjectsTable,
    RecentProject,
    $$RecentProjectsTableFilterComposer,
    $$RecentProjectsTableOrderingComposer,
    $$RecentProjectsTableAnnotationComposer,
    $$RecentProjectsTableCreateCompanionBuilder,
    $$RecentProjectsTableUpdateCompanionBuilder,
    (
      RecentProject,
      BaseReferences<_$AppDatabase, $RecentProjectsTable, RecentProject>
    ),
    RecentProject,
    PrefetchHooks Function()>;
typedef $$PreferencesTableCreateCompanionBuilder = PreferencesCompanion
    Function({
  required String key,
  required String value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$PreferencesTableUpdateCompanionBuilder = PreferencesCompanion
    Function({
  Value<String> key,
  Value<String> value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$PreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $PreferencesTable> {
  $$PreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$PreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $PreferencesTable> {
  $$PreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$PreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PreferencesTable> {
  $$PreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PreferencesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PreferencesTable,
    Preference,
    $$PreferencesTableFilterComposer,
    $$PreferencesTableOrderingComposer,
    $$PreferencesTableAnnotationComposer,
    $$PreferencesTableCreateCompanionBuilder,
    $$PreferencesTableUpdateCompanionBuilder,
    (Preference, BaseReferences<_$AppDatabase, $PreferencesTable, Preference>),
    Preference,
    PrefetchHooks Function()> {
  $$PreferencesTableTableManager(_$AppDatabase db, $PreferencesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PreferencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PreferencesCompanion(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PreferencesCompanion.insert(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$PreferencesTable, Preference>(table),
                    BaseReferences<_$AppDatabase, $PreferencesTable,
                        Preference>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PreferencesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PreferencesTable,
    Preference,
    $$PreferencesTableFilterComposer,
    $$PreferencesTableOrderingComposer,
    $$PreferencesTableAnnotationComposer,
    $$PreferencesTableCreateCompanionBuilder,
    $$PreferencesTableUpdateCompanionBuilder,
    (Preference, BaseReferences<_$AppDatabase, $PreferencesTable, Preference>),
    Preference,
    PrefetchHooks Function()>;
typedef $$ExecutionHistoryTableCreateCompanionBuilder
    = ExecutionHistoryCompanion Function({
  required String runId,
  Value<String?> projectId,
  Value<String?> testCaseId,
  Value<String?> testSuiteId,
  required String status,
  required DateTime startedAt,
  Value<DateTime?> finishedAt,
  Value<int?> durationMs,
  Value<String?> reportPath,
  Value<int> rowid,
});
typedef $$ExecutionHistoryTableUpdateCompanionBuilder
    = ExecutionHistoryCompanion Function({
  Value<String> runId,
  Value<String?> projectId,
  Value<String?> testCaseId,
  Value<String?> testSuiteId,
  Value<String> status,
  Value<DateTime> startedAt,
  Value<DateTime?> finishedAt,
  Value<int?> durationMs,
  Value<String?> reportPath,
  Value<int> rowid,
});

class $$ExecutionHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $ExecutionHistoryTable> {
  $$ExecutionHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get runId => $composableBuilder(
      column: $table.runId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get projectId => $composableBuilder(
      column: $table.projectId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get testCaseId => $composableBuilder(
      column: $table.testCaseId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get testSuiteId => $composableBuilder(
      column: $table.testSuiteId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
      column: $table.finishedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reportPath => $composableBuilder(
      column: $table.reportPath, builder: (column) => ColumnFilters(column));
}

class $$ExecutionHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $ExecutionHistoryTable> {
  $$ExecutionHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get runId => $composableBuilder(
      column: $table.runId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get projectId => $composableBuilder(
      column: $table.projectId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get testCaseId => $composableBuilder(
      column: $table.testCaseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get testSuiteId => $composableBuilder(
      column: $table.testSuiteId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
      column: $table.finishedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reportPath => $composableBuilder(
      column: $table.reportPath, builder: (column) => ColumnOrderings(column));
}

class $$ExecutionHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExecutionHistoryTable> {
  $$ExecutionHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get runId =>
      $composableBuilder(column: $table.runId, builder: (column) => column);

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get testCaseId => $composableBuilder(
      column: $table.testCaseId, builder: (column) => column);

  GeneratedColumn<String> get testSuiteId => $composableBuilder(
      column: $table.testSuiteId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
      column: $table.finishedAt, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => column);

  GeneratedColumn<String> get reportPath => $composableBuilder(
      column: $table.reportPath, builder: (column) => column);
}

class $$ExecutionHistoryTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ExecutionHistoryTable,
    ExecutionHistoryData,
    $$ExecutionHistoryTableFilterComposer,
    $$ExecutionHistoryTableOrderingComposer,
    $$ExecutionHistoryTableAnnotationComposer,
    $$ExecutionHistoryTableCreateCompanionBuilder,
    $$ExecutionHistoryTableUpdateCompanionBuilder,
    (
      ExecutionHistoryData,
      BaseReferences<_$AppDatabase, $ExecutionHistoryTable,
          ExecutionHistoryData>
    ),
    ExecutionHistoryData,
    PrefetchHooks Function()> {
  $$ExecutionHistoryTableTableManager(
      _$AppDatabase db, $ExecutionHistoryTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExecutionHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExecutionHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExecutionHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> runId = const Value.absent(),
            Value<String?> projectId = const Value.absent(),
            Value<String?> testCaseId = const Value.absent(),
            Value<String?> testSuiteId = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime> startedAt = const Value.absent(),
            Value<DateTime?> finishedAt = const Value.absent(),
            Value<int?> durationMs = const Value.absent(),
            Value<String?> reportPath = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ExecutionHistoryCompanion(
            runId: runId,
            projectId: projectId,
            testCaseId: testCaseId,
            testSuiteId: testSuiteId,
            status: status,
            startedAt: startedAt,
            finishedAt: finishedAt,
            durationMs: durationMs,
            reportPath: reportPath,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String runId,
            Value<String?> projectId = const Value.absent(),
            Value<String?> testCaseId = const Value.absent(),
            Value<String?> testSuiteId = const Value.absent(),
            required String status,
            required DateTime startedAt,
            Value<DateTime?> finishedAt = const Value.absent(),
            Value<int?> durationMs = const Value.absent(),
            Value<String?> reportPath = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ExecutionHistoryCompanion.insert(
            runId: runId,
            projectId: projectId,
            testCaseId: testCaseId,
            testSuiteId: testSuiteId,
            status: status,
            startedAt: startedAt,
            finishedAt: finishedAt,
            durationMs: durationMs,
            reportPath: reportPath,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ExecutionHistoryTable, ExecutionHistoryData>(
                        table),
                    BaseReferences<_$AppDatabase, $ExecutionHistoryTable,
                        ExecutionHistoryData>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ExecutionHistoryTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ExecutionHistoryTable,
    ExecutionHistoryData,
    $$ExecutionHistoryTableFilterComposer,
    $$ExecutionHistoryTableOrderingComposer,
    $$ExecutionHistoryTableAnnotationComposer,
    $$ExecutionHistoryTableCreateCompanionBuilder,
    $$ExecutionHistoryTableUpdateCompanionBuilder,
    (
      ExecutionHistoryData,
      BaseReferences<_$AppDatabase, $ExecutionHistoryTable,
          ExecutionHistoryData>
    ),
    ExecutionHistoryData,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$RecentProjectsTableTableManager get recentProjects =>
      $$RecentProjectsTableTableManager(_db, _db.recentProjects);
  $$PreferencesTableTableManager get preferences =>
      $$PreferencesTableTableManager(_db, _db.preferences);
  $$ExecutionHistoryTableTableManager get executionHistory =>
      $$ExecutionHistoryTableTableManager(_db, _db.executionHistory);
}
