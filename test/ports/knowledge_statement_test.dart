import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

void main() {
  group('knowledge statement fields', () {
    test('the key names are fixed', () {
      expect(statementKindKey, 'statementKind');
      expect(statementVerbatimKey, 'verbatim');
      expect(statementEmphasisKey, 'emphasis');
    });

    test('kinds are the six agreed values', () {
      expect(statementKinds,
          {'decision', 'task', 'question', 'state', 'fact', 'insight'});
    });

    test('statementKindOf reads a known kind', () {
      for (final k in statementKinds) {
        expect(statementKindOf({'statementKind': k}), k);
      }
    });

    test('statementKindOf is null when absent, unknown or not a string', () {
      expect(statementKindOf({}), isNull);
      expect(statementKindOf({'statementKind': 'rumor'}), isNull);
      expect(statementKindOf({'statementKind': 3}), isNull);
    });

    test('the legacy "kind" key is not read', () {
      expect(statementKindOf({'kind': 'decision'}), isNull);
    });

    test('verbatim and emphasis are true only for boolean true', () {
      expect(isVerbatimStatement({'verbatim': true}), isTrue);
      expect(isVerbatimStatement({'verbatim': 'true'}), isFalse);
      expect(isVerbatimStatement({}), isFalse);
      expect(isEmphasizedStatement({'emphasis': true}), isTrue);
      expect(isEmphasizedStatement({'emphasis': 1}), isFalse);
      expect(isEmphasizedStatement({}), isFalse);
    });
  });
}
