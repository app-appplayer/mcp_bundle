/// `SkillResult.output`: the value an `output` step returns (bundle spec 03
/// §3.5.1).
library;

import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

ExecutionMetadata metadata() {
  final t = DateTime.utc(2026, 1, 1);
  return ExecutionMetadata(
    skillId: 's',
    skillVersion: '1',
    procedureId: 'p',
    startedAt: t,
    finishedAt: t,
    duration: Duration.zero,
    stepsExecuted: 1,
    toolsCalled: const [],
  );
}

SkillResult result({dynamic output}) => SkillResult.success(
      claims: const [],
      evidenceRefs: const [],
      metadata: metadata(),
      asOf: DateTime.utc(2026, 1, 1),
      output: output,
    );

void main() {
  group('SkillResult.output', () {
    test('is null when nothing was returned and left out of the JSON', () {
      final r = result();
      expect(r.output, isNull);
      expect(r.toJson().containsKey('output'), isFalse);
    });

    test('a JSON written before the field existed reads as null', () {
      final json = result().toJson();
      expect(SkillResult.fromJson(json).output, isNull);
    });

    test('round-trips a scalar, a map and a list', () {
      for (final value in <Object>[
        'done',
        42,
        true,
        {'total': 3, 'items': [1, 2, 3]},
        [1, 'two', {'three': 3}],
      ]) {
        final back = SkillResult.fromJson(result(output: value).toJson());
        expect(back.output, value);
      }
    });

    test('a returned false or empty string is kept, not dropped', () {
      expect(result(output: false).toJson()['output'], false);
      expect(result(output: '').toJson()['output'], '');
    });

    test('success() passes it through', () {
      expect(result(output: 'x').output, 'x');
    });

    test('the other fields are unchanged by it', () {
      final json = result(output: 'x').toJson();
      expect(json['confidence'], 1.0);
      expect(json['claims'], isEmpty);
    });
  });
}
