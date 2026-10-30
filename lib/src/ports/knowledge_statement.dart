/// Field convention for a knowledge statement: a fact that records a
/// decision, task, question, state, fact or insight put into words.
///
/// The three keys ride in `FactRecord.content`. They are optional; a record
/// without them is an ordinary fact. See bundle spec 09 §9.1.2.1.
library;

/// `content` key: what kind of statement this is (one of [statementKinds]).
const String statementKindKey = 'statementKind';

/// `content` key: `true` when the statement's text is the source's exact words.
const String statementVerbatimKey = 'verbatim';

/// `content` key: `true` when the source stressed the statement.
const String statementEmphasisKey = 'emphasis';

/// The values `statementKind` may take, and `EvidenceFragment.type` takes for
/// a structured extraction.
const Set<String> statementKinds = {
  'decision',
  'task',
  'question',
  'state',
  'fact',
  'insight',
};

/// The statement kind in [content], or null when absent or not one of
/// [statementKinds].
String? statementKindOf(Map<String, dynamic> content) {
  final value = content[statementKindKey];
  return value is String && statementKinds.contains(value) ? value : null;
}

/// Whether [content] marks the statement as the source's exact words.
bool isVerbatimStatement(Map<String, dynamic> content) =>
    content[statementVerbatimKey] == true;

/// Whether [content] marks the statement as stressed by the source.
bool isEmphasizedStatement(Map<String, dynamic> content) =>
    content[statementEmphasisKey] == true;
