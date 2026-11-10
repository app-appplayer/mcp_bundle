import 'dart:convert';
import 'dart:io';

import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

Map<String, dynamic> _organization() => {
      'schemaVersion': '1.0.0',
      'workspaces': [
        {
          'id': 'company',
          'kind': 'org',
          'title': 'Company',
          'memberIds': ['kim'],
          'createdAt': '2026-01-02T03:04:05.000Z',
        },
        {
          'id': 'sales',
          'kind': 'org',
          'title': 'Sales',
          'locale': 'ko-KR',
          'timezone': 'Asia/Seoul',
          'parentId': 'company',
          'leadMemberId': 'kim',
          'memberIds': ['kim', 'helper'],
          'shares': [
            {'to': 'support'},
            {
              'to': 'legal',
              'kinds': ['decision']
            },
          ],
          'archivedAt': '2026-02-03T00:00:00.000Z',
          'presentation': {'order': 2},
        },
      ],
      'members': [
        {
          'kind': 'person',
          'id': 'kim',
          'displayName': 'Kim',
          'tags': ['ops'],
          'email': 'kim@example.com',
          'roleLabels': ['lead'],
          'accounts': [
            {'source': 'hub', 'uid': 'u_8f3a'},
          ],
        },
        {
          'kind': 'agent',
          'id': 'helper',
          'displayName': 'Helper',
          'agentId': 'reviewer',
          'credentialRef': 'cred/helper',
        },
      ],
      'tasks': [
        {
          'id': 'weekly',
          'workspaceId': 'sales',
          'kind': 'recurring',
          'title': 'Weekly report',
          'assignees': ['helper'],
          'skillIds': ['report'],
          'inputs': {'format': 'md'},
          'schedule': {'cron': '0 9 * * 1', 'timezone': 'Asia/Seoul'},
          'dueAt': '2026-03-01T00:00:00.000Z',
        },
        {
          'id': 'once',
          'workspaceId': 'sales',
          'kind': 'oneOff',
          'title': 'Once',
        },
      ],
      'triggers': [
        {
          'id': 'on-deal',
          'workspaceId': 'sales',
          'on': {'event': 'deal.closed', 'when': 'amount > 10'},
          'start': {'kind': 'process', 'ref': 'deal-flow'},
        },
        {
          'id': 'on-once',
          'workspaceId': 'sales',
          'on': {'event': 'x'},
          'start': {'kind': 'task', 'ref': 'once'},
        },
      ],
    };

Map<String, dynamic> _bundleJson({Map<String, dynamic>? organization}) => {
      'schemaVersion': '1.0.0',
      'manifest': {'id': 'com.example.org', 'name': 'Org', 'version': '1.0.0'},
      'agents': {
        'agents': [
          {'id': 'reviewer', 'name': 'Reviewer', 'role': 'reviewer'},
        ],
      },
      'behavior': {
        'definitions': [
          {'id': 'deal-flow', 'name': 'Deal flow'},
        ],
      },
      'skills': {
        'modules': [
          {'id': 'report', 'name': 'Report'},
        ],
      },
      if (organization != null) 'organization': organization,
    };

Set<String> _codes(ValidationResult r) => {for (final e in r.errors) e.code};

void main() {
  group('OrganizationSection model', () {
    test('every field round-trips through JSON', () {
      final json = _organization();
      expect(OrganizationSection.fromJson(json).toJson(), json);
    });

    test('lookups find entries by id', () {
      final org = OrganizationSection.fromJson(_organization());
      expect(org.findWorkspace('sales')?.parentId, 'company');
      expect(org.findMember('helper')?.agentId, 'reviewer');
      expect(org.findTask('once')?.kind, OrgTaskKind.oneOff);
      expect(org.findTask('nope'), isNull);
    });

    test('a malformed time is an error, not silently dropped', () {
      final json = _organization();
      (json['workspaces'] as List)[0]['createdAt'] = 'not a time';
      expect(() => OrganizationSection.fromJson(json), throwsFormatException);
    });
  });

  group('McpBundle with the organization section', () {
    test('a bundle without the section is unchanged', () {
      final json = _bundleJson();
      final bundle = McpBundle.fromJson(json);
      expect(bundle.organization, isNull);
      expect(bundle.toJson().containsKey('organization'), isFalse);
      expect(bundle.presentSections, isNot(contains('organization')));
    });

    test('the section is carried by fromJson, toJson and copyWith', () {
      final bundle =
          McpBundle.fromJson(_bundleJson(organization: _organization()));
      expect(bundle.organization?.workspaces, hasLength(2));
      expect(bundle.presentSections, contains('organization'));
      expect(bundle.toJson()['organization'], _organization());
      expect(bundle.copyWith().organization, isNotNull);
      expect(McpBundle.knownTopLevelKeys, contains('organization'));
    });

    test('the loader hands the section over and does not report it unmodeled',
        () {
      final bundle =
          McpBundleLoader.fromJson(_bundleJson(organization: _organization()));
      expect(bundle.organization?.members, hasLength(2));
      expect(bundle.extensions.containsKey('_unmodeledTopLevel'), isFalse);
    });

    test('write → loadDirectory → mutate keeps the section', () async {
      final tmp = await Directory.systemTemp.createTemp('org_section_');
      addTearDown(() => tmp.delete(recursive: true));
      final path = '${tmp.path}/org.mbd';
      await McpBundleWriter.writeDirectory(
          McpBundle.fromJson(_bundleJson(organization: _organization())), path);

      final loaded = await McpBundleLoader.loadDirectory(path);
      expect(loaded.organization?.toJson(), _organization());

      await McpBundleMutator.mutate<void>(path, fn: (current) async {
        final org = current.organization!;
        return MutationOutcome(
          updated: current.copyWith(
            organization: org.copyWith(workspaces: [
              ...org.workspaces,
              const OrgWorkspace(id: 'ops', kind: 'org', title: 'Ops'),
            ]),
          ),
          result: null,
        );
      });

      final again = await McpBundleLoader.loadDirectory(path);
      expect(again.organization?.workspaces.map((w) => w.id),
          ['company', 'sales', 'ops']);
      final onDisk = jsonDecode(File('$path/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
      expect(onDisk.containsKey('organization'), isTrue);
    });
  });

  group('validation', () {
    ValidationResult validate(Map<String, dynamic> org) =>
        McpBundleValidator.validate(
            McpBundle.fromJson(_bundleJson(organization: org)));

    test('a complete, consistent section is valid with no warnings', () {
      final r = validate(_organization());
      expect(r.errors, isEmpty);
      expect(
          r.warnings
              .where((w) => w.location?.startsWith('organization') ?? false),
          isEmpty);
    });

    test('duplicate ids are errors', () {
      final org = _organization();
      (org['members'] as List).add({
        'kind': 'person',
        'id': 'kim',
        'displayName': 'Kim again',
      });
      expect(_codes(validate(org)), contains(McpValidationCodes.duplicateId));
    });

    test('required fields and enum values are checked', () {
      final org = _organization();
      (org['workspaces'] as List).add({'id': 'x'});
      (org['members'] as List)
          .add({'kind': 'robot', 'id': 'r', 'displayName': 'R'});
      (org['tasks'] as List).add(
          {'id': 't', 'workspaceId': 'sales', 'kind': 'never', 'title': 'T'});
      final codes = _codes(validate(org));
      expect(codes, contains(McpValidationCodes.missingRequired));
      expect(codes, contains(McpValidationCodes.invalidValue));
    });

    test('references inside the section must resolve', () {
      final org = _organization();
      (org['workspaces'] as List)[1]['leadMemberId'] = 'ghost';
      (org['tasks'] as List)[1]['workspaceId'] = 'ghost';
      (org['triggers'] as List)[1]['start'] = {'kind': 'task', 'ref': 'ghost'};
      final r = validate(org);
      final where = r.errors.map((e) => e.location).toList();
      expect(where, contains('organization.workspaces[1].leadMemberId'));
      expect(where, contains('organization.tasks[1].workspaceId'));
      expect(where, contains('organization.triggers[1].start.ref'));
    });

    test('a parent in another bundle is allowed, a cycle is not', () {
      final org = _organization();
      (org['workspaces'] as List)[0]['parentId'] = 'elsewhere';
      expect(validate(org).errors, isEmpty);

      (org['workspaces'] as List)[0]['parentId'] = 'sales';
      expect(_codes(validate(org)),
          contains(McpValidationCodes.circularReference));
    });

    test('share kinds: absent means every kind, an empty list is invalid', () {
      final org = _organization();
      final shares = (org['workspaces'] as List)[1]['shares'] as List;
      expect(
          OrgShare.fromJson(shares[0] as Map<String, dynamic>).kinds, isNull);
      expect(validate(org).errors, isEmpty);

      shares[1]['kinds'] = <String>[];
      expect(validate(org).errors.map((e) => e.location),
          contains('organization.workspaces[1].shares[1].kinds'));
    });

    test('accounts: a person carries them and they round-trip', () {
      final org = OrganizationSection.fromJson(_organization());
      final kim = org.findMember('kim')!;
      expect(kim.accounts.single.source, 'hub');
      expect(kim.accounts.single.uid, 'u_8f3a');
      expect(org.findMember('helper')!.accounts, isEmpty);
      expect(
          OrgMember.fromJson(
                  const {'kind': 'person', 'id': 'p', 'displayName': 'P'})
              .toJson()
              .containsKey('accounts'),
          isFalse);
    });

    test(
        'accounts: empty source or uid, an agent with accounts, and one '
        'account on two members are errors', () {
      final org = _organization();
      final members = <Map<String, dynamic>>[
        for (final m in org['members'] as List)
          Map<String, dynamic>.from(m as Map),
      ];
      org['members'] = members;
      members[0]['accounts'] = [
        {'source': 'hub', 'uid': 'u_8f3a'},
        {'source': '', 'uid': 'x'},
        {'source': 'hub', 'uid': ''},
      ];
      members[1]['accounts'] = [
        {'source': 'hub', 'uid': 'bot'},
      ];
      members.add({
        'kind': 'person',
        'id': 'lee',
        'displayName': 'Lee',
        'accounts': [
          {'source': 'hub', 'uid': 'u_8f3a'},
        ],
      });
      final r = validate(org);
      final where = r.errors.map((e) => '${e.code}@${e.location}').toList();
      expect(
          where,
          contains('${McpValidationCodes.missingRequired}'
              '@organization.members[0].accounts[1].source'));
      expect(
          where,
          contains('${McpValidationCodes.missingRequired}'
              '@organization.members[0].accounts[2].uid'));
      expect(
          where,
          contains('${McpValidationCodes.invalidValue}'
              '@organization.members[1].accounts'));
      expect(
          where,
          contains('${McpValidationCodes.duplicateId}'
              '@organization.members[2].accounts[0]'));
      // The same account repeated on one member is not a second owner.
      members[2]['accounts'] = [
        {'source': 'other', 'uid': 'a'},
        {'source': 'other', 'uid': 'a'},
      ];
      expect(_codes(validate(org)),
          isNot(contains(McpValidationCodes.duplicateId)));
    });

    test('behavior steps carry assignee and gate; old steps are unchanged', () {
      final json = {
        'id': 'p',
        'name': 'P',
        'steps': [
          {
            'id': 'plain',
            'do': {'tool': 't'}
          },
          {
            'id': 'review',
            'assignee': 'kim',
            'gate': {
              'kind': 'approval',
              'approvers': ['kim', 'sales']
            },
          },
          {
            'id': 'open',
            'gate': {'kind': 'quality'},
          },
        ],
      };
      final def = BehaviorDefinition.fromJson(json);
      expect(def.toJson(), json);
      expect(def.steps[0].assignee, isNull);
      expect(def.steps[0].gate, isNull);
      expect(def.steps[0].toJson().keys, ['id', 'do']);
    });

    test(
        'behavior gate kind is checked, assignee and approvers resolve as '
        'warnings', () {
      final bundle = _bundleJson(organization: _organization());
      bundle['behavior'] = {
        'definitions': [
          {
            'id': 'deal-flow',
            'name': 'Deal flow',
            'steps': [
              {
                'id': 's1',
                'assignee': 'kim',
                'gate': {
                  'kind': 'approval',
                  'approvers': ['kim', 'sales']
                },
              },
              {
                'id': 's2',
                'assignee': 'ghost',
                'gate': {
                  'kind': 'approval',
                  'approvers': ['nobody']
                },
              },
              {
                'id': 's3',
                'gate': {'kind': 'vibes'},
              },
            ],
          },
        ],
      };
      final r = McpBundleValidator.validate(McpBundle.fromJson(bundle));
      expect(r.errors.map((e) => e.location),
          ['behavior.definitions[0].steps[2].gate.kind']);
      final where = r.warnings.map((w) => w.location).toList();
      expect(where, contains('behavior.definitions[0].steps[1].assignee'));
      expect(
          where, contains('behavior.definitions[0].steps[1].gate.approvers'));
      expect(where.where((w) => w!.contains('steps[0]')), isEmpty);
    });

    test('a recurring task needs a schedule', () {
      final org = _organization();
      (org['tasks'] as List)[0].remove('schedule');
      final r = validate(org);
      expect(r.errors.map((e) => e.location),
          contains('organization.tasks[0].schedule'));
    });

    test('ids in other sections that do not resolve are warnings only', () {
      final org = _organization();
      (org['members'] as List)[1]['agentId'] = 'ghost-agent';
      (org['tasks'] as List)[0]['skillIds'] = ['ghost-skill'];
      (org['triggers'] as List)[0]
          ['start'] = {'kind': 'process', 'ref': 'ghost'};
      final r = validate(org);
      expect(r.errors, isEmpty);
      final where = r.warnings.map((w) => w.location).toList();
      expect(where, contains('organization.members[1].agentId'));
      expect(where, contains('organization.tasks[0].skillIds'));
      expect(where, contains('organization.triggers[0].start.ref'));
    });
  });
}
