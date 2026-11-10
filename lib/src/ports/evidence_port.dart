/// Evidence Port - Evidence extraction and classification.
///
/// Capability-named port for evidence fragment extraction, confidence
/// scoring, and classification. Extracted from `knowledge_ports.dart` per
/// REDESIGN-PLAN.md Phase 1a (0.1.0-a2).
///
/// Provider: `mcp_fact_graph`.
library;

/// Port for evidence extraction operations.
///
/// Used by the fact graph to extract and evaluate evidence fragments.
abstract class EvidencePort {
  /// Extract fragments from content.
  Future<List<EvidenceFragment>> extractFragments(
    String content,
    String mimeType,
  );

  /// Compute confidence score for a fragment.
  Future<double> computeConfidence(String fragment);

  /// Classify fragment type.
  Future<String> classifyFragment(String fragment);
}

/// An [EvidencePort] that also reads the host's scales while extracting.
///
/// A host checks for it with `is`; a port without it extracts as before.
abstract interface class ScaleAwareEvidencePort implements EvidencePort {
  /// Extract fragments from content, each with the measured values its
  /// words name on [scales] (JSON: `scaleId`, `dimension`, `unit`,
  /// `bands[{label, min, max, level?, words?}]`) in
  /// [EvidenceFragment.values]. The scale words are read first,
  /// deterministically; a model may only choose one of a scale's band
  /// labels for a fragment whose words name no band but speak of its
  /// dimension.
  Future<List<EvidenceFragment>> extractFragmentsOnScales(
    String content,
    String mimeType,
    List<Map<String, dynamic>> scales,
  );
}

/// Evidence fragment.
class EvidenceFragment {
  /// Fragment text.
  final String text;

  /// Fragment type (claim, fact, opinion, etc.).
  final String type;

  /// Confidence score.
  final double confidence;

  /// Source offset in original content.
  final int? sourceOffset;

  /// Source length in original content.
  final int? sourceLength;

  /// Whether [text] is the source's exact words (not a paraphrase).
  final bool verbatim;

  /// Whether the source stressed this unit (repetition, intensifier,
  /// correction).
  final bool emphasis;

  /// Names the unit is about. Hints only; not resolved to entities here.
  final List<String> entityHints;

  /// The unit's measured values by dimension, read through the host's
  /// scales: `{dimension: {value | min, max, unit, scaleId, label}}`.
  final Map<String, Map<String, dynamic>> values;

  const EvidenceFragment({
    required this.text,
    required this.type,
    required this.confidence,
    this.sourceOffset,
    this.sourceLength,
    this.verbatim = false,
    this.emphasis = false,
    this.entityHints = const [],
    this.values = const {},
  });
}

/// Stub evidence port for testing.
class StubEvidencePort implements EvidencePort {
  const StubEvidencePort();

  @override
  Future<List<EvidenceFragment>> extractFragments(
    String content,
    String mimeType,
  ) async {
    return [];
  }

  @override
  Future<double> computeConfidence(String fragment) async {
    return 0.5;
  }

  @override
  Future<String> classifyFragment(String fragment) async {
    return 'unknown';
  }
}
