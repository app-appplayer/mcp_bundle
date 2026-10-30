/// `${...}` interpolation over any evaluator (bundle spec 11 §11.7).
///
/// The evaluator is a callback, so every runtime that fills templates (skill
/// steps, behavior arguments) applies the same rules whatever expression
/// engine it has.
library;

import 'dart:async';

/// Evaluates one expression (the text between `${` and `}`).
typedef InterpolationEvaluator = FutureOr<dynamic> Function(String expression);

/// Renders [template] as text.
///
/// Each `${...}` is replaced by the evaluated value (`null` becomes the empty
/// string). An expression that fails renders as the empty string. `\$` is a
/// literal dollar sign. Braces inside quoted strings do not close an
/// expression.
Future<String> renderInterpolation(
  String template,
  InterpolationEvaluator evaluate,
) async {
  final out = StringBuffer();
  var i = 0;
  while (i < template.length) {
    final c = template[i];
    if (c == r'\' && i + 1 < template.length && template[i + 1] == r'$') {
      out.write(r'$');
      i += 2;
      continue;
    }
    if (c == r'$' && i + 1 < template.length && template[i + 1] == '{') {
      final end = _closingBrace(template, i + 2);
      if (end < 0) {
        out.write(template.substring(i));
        break;
      }
      try {
        final value = await evaluate(template.substring(i + 2, end));
        out.write(value?.toString() ?? '');
      } catch (_) {
        // An expression that fails renders as the empty string.
      }
      i = end + 1;
      continue;
    }
    out.write(c);
    i += 1;
  }
  return out.toString();
}

/// Renders the templates in [value] at any depth of maps and lists.
///
/// A string that is exactly one `${...}` takes the value of that expression
/// with its type (a number stays a number, a list a list); any other string
/// is rendered as text; non-strings are kept. A single expression that fails
/// yields the empty string.
Future<dynamic> renderInterpolatedValue(
  dynamic value,
  InterpolationEvaluator evaluate,
) async {
  if (value is String) {
    final single = singleInterpolationExpression(value);
    if (single != null) {
      try {
        return await evaluate(single);
      } catch (_) {
        return '';
      }
    }
    return renderInterpolation(value, evaluate);
  }
  if (value is Map) {
    return {
      for (final entry in value.entries)
        entry.key: await renderInterpolatedValue(entry.value, evaluate),
    };
  }
  if (value is List) {
    return [
      for (final item in value) await renderInterpolatedValue(item, evaluate),
    ];
  }
  return value;
}

/// The expression of [text] when [text] is exactly one `${...}` (nothing
/// before or after it), otherwise null.
String? singleInterpolationExpression(String text) {
  if (text.startsWith(r'${') && _closingBrace(text, 2) == text.length - 1) {
    return text.substring(2, text.length - 1);
  }
  return null;
}

/// Index of the `}` that closes an expression starting at [from], or -1.
/// Braces inside quoted strings do not count.
int _closingBrace(String text, int from) {
  var depth = 1;
  String? quote;
  for (var i = from; i < text.length; i++) {
    final c = text[i];
    if (quote != null) {
      if (c == r'\') {
        i += 1;
      } else if (c == quote) {
        quote = null;
      }
      continue;
    }
    if (c == '"' || c == "'") {
      quote = c;
    } else if (c == '{') {
      depth += 1;
    } else if (c == '}') {
      depth -= 1;
      if (depth == 0) return i;
    }
  }
  return -1;
}
