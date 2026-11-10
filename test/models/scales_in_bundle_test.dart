// Scales in a bundle (03_Sections §3.5 `Scale`, §3.8 profile `scales`) and
// the evidence port's scale choice (09_Port_Catalog).
import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

void main() {
  const severity = {
    'scaleId': 'severity',
    'dimension': 'severity',
    'unit': 'level',
    'bands': [
      {
        'label': 'minor',
        'min': 1,
        'max': 1,
        'words': {
          'ko': ['경미'],
        },
      },
      {'label': 'serious', 'min': 3, 'max': 3, 'level': 0},
    ],
  };

  McpBundle bundle({
    List<Map<String, dynamic>> scales = const [],
    Map<String, int> levels = const {},
  }) =>
      McpBundle(
        manifest: const BundleManifest(
            id: 'test.bundle', name: 'Test', version: '1.0.0'),
        skills: SkillSection(modules: [
          SkillModule(id: 'triage', name: 'Triage', scales: scales),
        ]),
        profiles: ProfilesSection(profiles: [
          ProfileDefinition(id: 'clerk', name: 'Clerk', scales: levels),
        ]),
      );

  test('a skill module carries scales and they round-trip', () {
    final m = SkillModule.fromJson({
      'id': 'triage',
      'name': 'Triage',
      'scales': [severity, 'not a scale'],
    });
    expect(m.scales, hasLength(1));
    expect(m.scales.single['scaleId'], 'severity');
    expect(
        SkillModule.fromJson(m.toJson()).scales.single['bands'], hasLength(2));
    final plain = const SkillModule(id: 'a', name: 'A');
    expect(plain.toJson().containsKey('scales'), isFalse);
  });

  test('a profile carries scale levels and they round-trip', () {
    final p = ProfileDefinition.fromJson({
      'id': 'clerk',
      'name': 'Clerk',
      'scales': {'color.hue': 1, 'severity': 0, 'bad': 'x'},
    });
    expect(p.scales, {'color.hue': 1, 'severity': 0});
    expect(ProfileDefinition.fromJson(p.toJson()).scales, p.scales);
    expect(p.copyWith(scales: {'x': 2}).scales, {'x': 2});
    expect(p.copyWith().scales, p.scales);
    expect(
        const ProfileDefinition(id: 'a', name: 'A')
            .toJson()
            .containsKey('scales'),
        isFalse);
  });

  test('well-formed scales and levels validate', () {
    final r = McpBundleValidator.validate(
        bundle(scales: [severity], levels: {'severity': 0}));
    expect(r.errors, isEmpty);
  });

  test('malformed scales and negative levels are errors', () {
    final r = McpBundleValidator.validate(bundle(scales: [
      severity,
      severity,
      {
        'scaleId': '',
        'dimension': '',
        'bands': [
          {'label': '', 'min': 3, 'max': 1},
          'not a band',
        ],
      },
    ], levels: {
      'severity': -1,
    }));
    final at = r.errors.map((e) => '${e.code} ${e.location}').toList();
    expect(
        at,
        containsAll([
          'DUPLICATE_ID skills.modules[0].scales[1].scaleId',
          'MISSING_REQUIRED skills.modules[0].scales[2].scaleId',
          'MISSING_REQUIRED skills.modules[0].scales[2].dimension',
          'MISSING_REQUIRED skills.modules[0].scales[2].bands[0].label',
          'INVALID_VALUE skills.modules[0].scales[2].bands[0]',
          'MISSING_REQUIRED skills.modules[0].scales[2].bands[1].label',
          'INVALID_VALUE skills.modules[0].scales[2].bands[1]',
          'INVALID_VALUE profiles.profiles[0].scales.severity',
        ]));
  });

  test('a fragment carries measured values; the scale-aware port is opt-in',
      () async {
    const f = EvidenceFragment(
      text: 'The leak is serious.',
      type: 'fact',
      confidence: 0.9,
      values: {
        'severity': {'min': 3, 'max': 3, 'unit': 'level', 'label': 'serious'},
      },
    );
    expect(f.values['severity']!['label'], 'serious');
    const plain = EvidenceFragment(text: 't', type: 'fact', confidence: 1);
    expect(plain.values, isEmpty);
    const EvidencePort port = StubEvidencePort();
    expect(port is ScaleAwareEvidencePort, isFalse);
    final aware = _Aware();
    expect(aware, isA<EvidencePort>());
    expect(
        (await aware.extractFragmentsOnScales('x', 'text/plain', [severity]))
            .single
            .values,
        isNotEmpty);
  });
}

class _Aware implements ScaleAwareEvidencePort {
  @override
  Future<List<EvidenceFragment>> extractFragmentsOnScales(String content,
          String mimeType, List<Map<String, dynamic>> scales) async =>
      [
        EvidenceFragment(text: content, type: 'fact', confidence: 1, values: {
          'severity': {'min': 3, 'max': 3, 'unit': 'level'},
        }),
      ];

  @override
  Future<List<EvidenceFragment>> extractFragments(
          String content, String mimeType) async =>
      const [];

  @override
  Future<double> computeConfidence(String fragment) async => 1;

  @override
  Future<String> classifyFragment(String fragment) async => 'fact';
}
