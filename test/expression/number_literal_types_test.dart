// Bundle spec §11.2: an integer literal is an `int`, a decimal literal a
// `double`, and arithmetic keeps the type — `/` is always a `double`. The
// lexer read every literal as a `double`, so `ticket.number + 1` came out as
// `43.0` and an interpolated count printed with a trailing `.0`.
import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

Object? _eval(String source, [Map<String, dynamic> vars = const {}]) =>
    ExpressionEvaluator(EvaluationContext(variables: vars))
        .evaluate(Parser(Lexer(source).tokenize()).parse())
        .value;

void main() {
  test('integer literals are ints, decimals are doubles', () {
    expect(_eval('42'), isA<int>());
    expect(_eval('4.2'), isA<double>());
    expect(_eval('1e3'), isA<double>());
  });

  test('int arithmetic stays int; division and doubles give double', () {
    expect(_eval('ticket.number + 1', {'ticket': {'number': 42}}), isA<int>());
    expect(_eval('2 * 3'), 6);
    expect(_eval('2 * 3'), isA<int>());
    expect(_eval('7 % 4'), isA<int>());
    expect(_eval('2 ** 3'), isA<int>());
    expect(_eval('6 / 3'), isA<double>());
    expect(_eval('1 + 0.5'), isA<double>());
  });

  test('an interpolated integer has no trailing .0', () async {
    final ctx = EvaluationContext(variables: {
      'ticket': {'number': 42},
    });
    Object? eval(String s) =>
        ExpressionEvaluator(ctx).evaluate(Parser(Lexer(s).tokenize()).parse()).value;
    expect(await renderInterpolation(r'Next: ${ticket.number + 1}', eval),
        'Next: 43');
  });

  test('a literal index reads a list', () {
    expect(_eval('items[1]', {'items': ['a', 'b']}), 'b');
  });
}
