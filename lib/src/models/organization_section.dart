/// Organization section models for MCP Bundle.
///
/// Carries the organization configuration a bundle needs so any host opens
/// the same organization: a workspace tree, its members, task definitions
/// and triggers. Definitions only — task state and run history belong to the
/// host's store. Processes are `behavior` definitions and agent members
/// point at `agents` definitions, so neither is repeated here.
library;

/// A section containing the organization configuration.
class OrganizationSection {
  /// Schema version for the organization section.
  final String schemaVersion;

  /// Workspace properties.
  final List<OrgWorkspace> workspaces;

  /// People and agent members.
  final List<OrgMember> members;

  /// Task definitions.
  final List<OrgTask> tasks;

  /// Event-to-start rules.
  final List<OrgTrigger> triggers;

  const OrganizationSection({
    this.schemaVersion = '1.0.0',
    this.workspaces = const [],
    this.members = const [],
    this.tasks = const [],
    this.triggers = const [],
  });

  /// Create from JSON.
  factory OrganizationSection.fromJson(Map<String, dynamic> json) {
    return OrganizationSection(
      schemaVersion: json['schemaVersion'] as String? ?? '1.0.0',
      workspaces: _list(json['workspaces'], OrgWorkspace.fromJson),
      members: _list(json['members'], OrgMember.fromJson),
      tasks: _list(json['tasks'], OrgTask.fromJson),
      triggers: _list(json['triggers'], OrgTrigger.fromJson),
    );
  }

  /// Convert to JSON.
  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        if (workspaces.isNotEmpty)
          'workspaces': workspaces.map((e) => e.toJson()).toList(),
        if (members.isNotEmpty)
          'members': members.map((e) => e.toJson()).toList(),
        if (tasks.isNotEmpty) 'tasks': tasks.map((e) => e.toJson()).toList(),
        if (triggers.isNotEmpty)
          'triggers': triggers.map((e) => e.toJson()).toList(),
      };

  /// Whether this section declares nothing.
  bool get isEmpty =>
      workspaces.isEmpty &&
      members.isEmpty &&
      tasks.isEmpty &&
      triggers.isEmpty;

  /// Whether this section declares something.
  bool get isNotEmpty => !isEmpty;

  /// Find a workspace by id.
  OrgWorkspace? findWorkspace(String id) {
    for (final w in workspaces) {
      if (w.id == id) return w;
    }
    return null;
  }

  /// Find a member by id.
  OrgMember? findMember(String id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Find a task by id.
  OrgTask? findTask(String id) {
    for (final t in tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Create a copy with modifications.
  OrganizationSection copyWith({
    String? schemaVersion,
    List<OrgWorkspace>? workspaces,
    List<OrgMember>? members,
    List<OrgTask>? tasks,
    List<OrgTrigger>? triggers,
  }) {
    return OrganizationSection(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      workspaces: workspaces ?? this.workspaces,
      members: members ?? this.members,
      tasks: tasks ?? this.tasks,
      triggers: triggers ?? this.triggers,
    );
  }
}

/// A read-only, kind-limited, non-transitive opening of a workspace.
class OrgShare {
  /// The workspace id this share opens to (possibly in another bundle).
  final String to;

  /// Host-defined statement kinds. Null means every kind; there is no
  /// wildcard value and an empty list is invalid.
  final List<String>? kinds;

  const OrgShare({required this.to, this.kinds});

  factory OrgShare.fromJson(Map<String, dynamic> json) => OrgShare(
        to: json['to'] as String? ?? '',
        kinds: json['kinds'] is List ? _strings(json['kinds']) : null,
      );

  Map<String, dynamic> toJson() => {
        'to': to,
        if (kinds != null) 'kinds': kinds,
      };
}

/// Workspace properties.
class OrgWorkspace {
  /// Unique identifier.
  final String id;

  /// Host-chosen classification string; the format gives it no meaning.
  final String kind;

  /// Display title.
  final String title;

  /// Locale name (not checked).
  final String? locale;

  /// Timezone name (not checked).
  final String? timezone;

  /// Parent workspace id. The parent may live in another bundle.
  final String? parentId;

  /// The unit's lead — a member id of this section.
  final String? leadMemberId;

  /// Member ids that belong to this workspace.
  final List<String> memberIds;

  /// What this workspace opens to others.
  final List<OrgShare> shares;

  /// When the workspace was archived; present means archived.
  final DateTime? archivedAt;

  /// When the workspace was created.
  final DateTime? createdAt;

  /// Free-form display hints; no rule reads it.
  final Map<String, dynamic> presentation;

  const OrgWorkspace({
    required this.id,
    required this.kind,
    required this.title,
    this.locale,
    this.timezone,
    this.parentId,
    this.leadMemberId,
    this.memberIds = const [],
    this.shares = const [],
    this.archivedAt,
    this.createdAt,
    this.presentation = const {},
  });

  factory OrgWorkspace.fromJson(Map<String, dynamic> json) => OrgWorkspace(
        id: json['id'] as String? ?? '',
        kind: json['kind'] as String? ?? '',
        title: json['title'] as String? ?? '',
        locale: json['locale'] as String?,
        timezone: json['timezone'] as String?,
        parentId: json['parentId'] as String?,
        leadMemberId: json['leadMemberId'] as String?,
        memberIds: _strings(json['memberIds']),
        shares: _list(json['shares'], OrgShare.fromJson),
        archivedAt: _time(json['archivedAt']),
        createdAt: _time(json['createdAt']),
        presentation: _map(json['presentation']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'title': title,
        if (locale != null) 'locale': locale,
        if (timezone != null) 'timezone': timezone,
        if (parentId != null) 'parentId': parentId,
        if (leadMemberId != null) 'leadMemberId': leadMemberId,
        if (memberIds.isNotEmpty) 'memberIds': memberIds,
        if (shares.isNotEmpty) 'shares': shares.map((s) => s.toJson()).toList(),
        if (archivedAt != null)
          'archivedAt': archivedAt!.toUtc().toIso8601String(),
        if (createdAt != null)
          'createdAt': createdAt!.toUtc().toIso8601String(),
        if (presentation.isNotEmpty) 'presentation': presentation,
      };
}

/// Member kinds.
class OrgMemberKind {
  static const String person = 'person';
  static const String agent = 'agent';

  static const List<String> values = [person, agent];
}

/// An outside account a person signs in with to be a member: login proof,
/// not identity (the member id is the identity).
class OrgAccount {
  /// The identity source, for example `hub`.
  final String source;

  /// The subject the source names the person by.
  final String uid;

  const OrgAccount({required this.source, required this.uid});

  factory OrgAccount.fromJson(Map<String, dynamic> json) => OrgAccount(
        source: json['source'] as String? ?? '',
        uid: json['uid'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {'source': source, 'uid': uid};
}

/// A person or agent member.
class OrgMember {
  /// `person` or `agent` (see [OrgMemberKind]).
  final String kind;

  /// Unique identifier.
  final String id;

  /// Display name.
  final String displayName;

  /// Free labels.
  final List<String> tags;

  /// Person only: email address.
  final String? email;

  /// Person only: informational role labels.
  final List<String> roleLabels;

  /// Person only: the outside accounts this person signs in with. Empty:
  /// the member is reached only through an invitation the host issues.
  final List<OrgAccount> accounts;

  /// Agent only: the `agents` definition id this member runs as.
  final String? agentId;

  /// Agent only: opaque reference to a host-held credential.
  final String? credentialRef;

  const OrgMember({
    required this.kind,
    required this.id,
    required this.displayName,
    this.tags = const [],
    this.email,
    this.roleLabels = const [],
    this.accounts = const [],
    this.agentId,
    this.credentialRef,
  });

  factory OrgMember.fromJson(Map<String, dynamic> json) => OrgMember(
        kind: json['kind'] as String? ?? '',
        id: json['id'] as String? ?? '',
        displayName: json['displayName'] as String? ?? '',
        tags: _strings(json['tags']),
        email: json['email'] as String?,
        roleLabels: _strings(json['roleLabels']),
        accounts: _list(json['accounts'], OrgAccount.fromJson),
        agentId: json['agentId'] as String?,
        credentialRef: json['credentialRef'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'kind': kind,
        'id': id,
        'displayName': displayName,
        if (tags.isNotEmpty) 'tags': tags,
        if (email != null) 'email': email,
        if (roleLabels.isNotEmpty) 'roleLabels': roleLabels,
        if (accounts.isNotEmpty)
          'accounts': accounts.map((a) => a.toJson()).toList(),
        if (agentId != null) 'agentId': agentId,
        if (credentialRef != null) 'credentialRef': credentialRef,
      };
}

/// Task kinds.
class OrgTaskKind {
  static const String oneOff = 'oneOff';
  static const String recurring = 'recurring';
  static const String sustained = 'sustained';

  static const List<String> values = [oneOff, recurring, sustained];
}

/// A recurrence rule.
class OrgSchedule {
  /// Cron expression (not checked here).
  final String cron;

  /// Timezone name for the expression.
  final String? timezone;

  const OrgSchedule({required this.cron, this.timezone});

  factory OrgSchedule.fromJson(Map<String, dynamic> json) => OrgSchedule(
        cron: json['cron'] as String? ?? '',
        timezone: json['timezone'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'cron': cron,
        if (timezone != null) 'timezone': timezone,
      };
}

/// A task definition.
class OrgTask {
  /// Unique identifier.
  final String id;

  /// The workspace this task belongs to.
  final String workspaceId;

  /// `oneOff`, `recurring` or `sustained` (see [OrgTaskKind]).
  final String kind;

  /// Display title.
  final String title;

  /// Assigned member ids.
  final List<String> assignees;

  /// Skill ids the task uses.
  final List<String> skillIds;

  /// Free-form inputs.
  final Map<String, dynamic> inputs;

  /// Recurrence; required when [kind] is `recurring`.
  final OrgSchedule? schedule;

  /// Due time.
  final DateTime? dueAt;

  const OrgTask({
    required this.id,
    required this.workspaceId,
    required this.kind,
    required this.title,
    this.assignees = const [],
    this.skillIds = const [],
    this.inputs = const {},
    this.schedule,
    this.dueAt,
  });

  factory OrgTask.fromJson(Map<String, dynamic> json) => OrgTask(
        id: json['id'] as String? ?? '',
        workspaceId: json['workspaceId'] as String? ?? '',
        kind: json['kind'] as String? ?? '',
        title: json['title'] as String? ?? '',
        assignees: _strings(json['assignees']),
        skillIds: _strings(json['skillIds']),
        inputs: _map(json['inputs']),
        schedule: json['schedule'] is Map
            ? OrgSchedule.fromJson(
                Map<String, dynamic>.from(json['schedule'] as Map))
            : null,
        dueAt: _time(json['dueAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'workspaceId': workspaceId,
        'kind': kind,
        'title': title,
        if (assignees.isNotEmpty) 'assignees': assignees,
        if (skillIds.isNotEmpty) 'skillIds': skillIds,
        if (inputs.isNotEmpty) 'inputs': inputs,
        if (schedule != null) 'schedule': schedule!.toJson(),
        if (dueAt != null) 'dueAt': dueAt!.toUtc().toIso8601String(),
      };
}

/// The event a trigger listens for.
class OrgTriggerOn {
  /// Event kind.
  final String event;

  /// Optional condition expression.
  final String? when;

  const OrgTriggerOn({required this.event, this.when});

  factory OrgTriggerOn.fromJson(Map<String, dynamic> json) => OrgTriggerOn(
        event: json['event'] as String? ?? '',
        when: json['when'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'event': event,
        if (when != null) 'when': when,
      };
}

/// What a trigger starts.
class OrgTriggerStart {
  /// Process start target kind.
  static const String process = 'process';

  /// Task start target kind.
  static const String task = 'task';

  static const List<String> kinds = [process, task];

  /// `process` (a `behavior` definition id) or `task` (a task id).
  final String kind;

  /// The id of the target.
  final String ref;

  const OrgTriggerStart({required this.kind, required this.ref});

  factory OrgTriggerStart.fromJson(Map<String, dynamic> json) =>
      OrgTriggerStart(
        kind: json['kind'] as String? ?? '',
        ref: json['ref'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {'kind': kind, 'ref': ref};
}

/// An event-to-start rule.
class OrgTrigger {
  /// Unique identifier.
  final String id;

  /// The workspace this trigger belongs to.
  final String workspaceId;

  /// The event that fires it.
  final OrgTriggerOn on;

  /// What it starts.
  final OrgTriggerStart start;

  const OrgTrigger({
    required this.id,
    required this.workspaceId,
    required this.on,
    required this.start,
  });

  factory OrgTrigger.fromJson(Map<String, dynamic> json) => OrgTrigger(
        id: json['id'] as String? ?? '',
        workspaceId: json['workspaceId'] as String? ?? '',
        on: OrgTriggerOn.fromJson(_map(json['on'])),
        start: OrgTriggerStart.fromJson(_map(json['start'])),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'workspaceId': workspaceId,
        'on': on.toJson(),
        'start': start.toJson(),
      };
}

List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) fromJson) =>
    v is List
        ? v.map((e) => fromJson(Map<String, dynamic>.from(e as Map))).toList()
        : const [];

List<String> _strings(dynamic v) =>
    v is List ? v.map((e) => '$e').toList() : const [];

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

DateTime? _time(dynamic v) => v is String ? DateTime.parse(v) : null;
