/// `${...}` interpolation over any evaluator (bundle spec 11 §11.7).
library;

import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

dynamic lookup(String expr) {
  const vars = {
    'n': 3,
    'name': 'ann',
    'xs': [1, 2],
    'm': {'k': 'v'},
    'gone': null,
  };
  if (expr == 'boom') throw StateError('x');
  return vars[expr.trim()];
}

void main() {
  group('renderInterpolation', () {
    Future<String> r(String t) => renderInterpolation(t, lookup);

    test('replaces each expression and keeps the text around it', () async {
      expect(await r(r'hi ${name}, n=${n}'), 'hi ann, n=3');
    });

    test('null and a failing expression render as the empty string', () async {
      expect(await r(r'[${gone}][${boom}]'), '[][]');
    });

    test('a backslash dollar is a literal dollar sign', () async {
      expect(await r(r'\$1.00 and \${name}'), r'$1.00 and ${name}');
    });

    test('an unclosed expression is left as written', () async {
      expect(await r(r'a ${name'), r'a ${name');
    });

    test('a brace inside a quoted string does not close the expression',
        () async {
      var seen = '';
      await renderInterpolation(r'${ "}" }', (e) {
        seen = e;
        return 1;
      });
      expect(seen, ' "}" ');
    });

    test('an expression may contain nested braces', () async {
      var seen = '';
      await renderInterpolation(r'${ {a: 1} }', (e) {
        seen = e;
        return 1;
      });
      expect(seen, ' {a: 1} ');
    });

    test('plain text is returned unchanged', () async {
      expect(await r('no templates here'), 'no templates here');
    });
  });

  group('singleInterpolationExpression', () {
    test('returns the expression only when the text is exactly one', () {
      expect(singleInterpolationExpression(r'${a.b}'), 'a.b');
      expect(singleInterpolationExpression(r'${ "}" }'), ' "}" ');
      expect(singleInterpolationExpression(r' ${a}'), isNull);
      expect(singleInterpolationExpression(r'${a} '), isNull);
      expect(singleInterpolationExpression(r'${a}${b}'), isNull);
      expect(singleInterpolationExpression('plain'), isNull);
      expect(singleInterpolationExpression(r'${a'), isNull);
    });
  });

  group('renderInterpolatedValue', () {
    Future<dynamic> v(dynamic x) => renderInterpolatedValue(x, lookup);

    test('a string that is exactly one expression keeps the type', () async {
      expect(await v(r'${n}'), 3);
      expect(await v(r'${xs}'), [1, 2]);
      expect(await v(r'${m}'), {'k': 'v'});
      expect(await v(r'${gone}'), isNull);
    });

    test('a failing single expression becomes the empty string', () async {
      expect(await v(r'${boom}'), '');
    });

    test('text around the expression makes the value text', () async {
      expect(await v(r'n=${n}'), 'n=3');
      expect(await v(r' ${n}'), ' 3');
    });

    test('maps and lists are walked at any depth, other values are kept',
        () async {
      expect(
          await v({
            'a': [r'${n}', 'plain', 7, true, null],
            'b': {
              'c': [
                {'d': r'x${name}'},
              ],
            },
          }),
          {
            'a': [3, 'plain', 7, true, null],
            'b': {
              'c': [
                {'d': 'xann'},
              ],
            },
          });
    });

    test('an asynchronous evaluator works', () async {
      expect(
          await renderInterpolatedValue(
              r'${n}', (e) => Future.delayed(Duration.zero, () => 9)),
          9);
    });
  });
}
