/// The built-in `parseJson` function (bundle spec 11 §11.5).
library;

import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

void main() {
  final fns = ExpressionFunctions();
  dynamic parse(dynamic v) => fns.call('parseJson', [v]);

  test('is a registered built-in', () {
    expect(fns.has('parseJson'), isTrue);
  });

  test('reads an object, a list, a number, a string, a boolean and null', () {
    expect(parse('{"score": 0.8, "tags": ["a"]}'),
        {'score': 0.8, 'tags': ['a']});
    expect(parse('[1, 2]'), [1, 2]);
    expect(parse('42'), 42);
    expect(parse('"x"'), 'x');
    expect(parse('true'), true);
    expect(parse('null'), isNull);
  });

  test('ignores whitespace around the text', () {
    expect(parse('  \n{"a": 1}\n '), {'a': 1});
  });

  test('removes one surrounding code fence, with or without a language', () {
    expect(parse('```json\n{"score": 1}\n```'), {'score': 1});
    expect(parse('```\n[1]\n```'), [1]);
    expect(parse('  ```json\n{"a": 2}\n```  '), {'a': 2});
  });

  test('a map or a list is returned as it is', () {
    final m = {'a': 1};
    expect(identical(parse(m), m), isTrue);
    expect(parse([1]), [1]);
  });

  test('text that is not JSON throws, it is not read as null', () {
    for (final bad in ['', '   ', 'not json', '{"a": ', '```json\n{"a": 1}']) {
      expect(() => parse(bad), throwsFormatException, reason: bad);
    }
  });

  test('null stays null and a number is read as its text', () {
    expect(parse(null), isNull);
    expect(parse(3), 3);
  });

  test('works inside an expression', () {
    final tokens =
        Lexer('parseJson(reply).score >= 0.7').tokenize();
    final ast = Parser(tokens).parse();
    final ctx = EvaluationContext(
        variables: {'reply': '```json\n{"score": 0.9}\n```'});
    expect(ExpressionEvaluator(ctx).evaluateOrThrow(ast), isTrue);
  });

  test('an unreadable reply fails the evaluation', () {
    final ast = Parser(Lexer('parseJson(reply)').tokenize()).parse();
    final ctx = EvaluationContext(variables: {'reply': 'sorry'});
    expect(ExpressionEvaluator(ctx).evaluate(ast).success, isFalse);
  });
}
