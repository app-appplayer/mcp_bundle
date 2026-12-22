/// Device and client permissions a bundle asks the host for.
///
/// Bundle spec 02 §2.3.2. The declaration has the shape of the UI DSL page
/// `permissions` (mcp_ui_dsl 08 §8.4.2) and covers the whole app: its
/// screens and its JS tools.
library;

/// The manifest's `permissions` declaration.
///
/// The declaration is kept as written so that a host supporting more of
/// the page declaration than this class reads still finds every field, and
/// so that [toJson] writes back what was read. A declaration narrows what
/// the app may do; the person's consent is the host's to ask for.
class ClientPermissions {
  /// The declaration as written in the manifest.
  final Map<String, dynamic> json;

  /// Creates a declaration from its JSON form.
  const ClientPermissions([this.json = const {}]);

  /// An empty declaration: the app asks for nothing.
  static const ClientPermissions empty = ClientPermissions();

  /// Reads the manifest's `permissions` value. Anything that is not a JSON
  /// object reads as [empty].
  factory ClientPermissions.fromJson(Object? value) {
    if (value is Map<String, dynamic>) {
      return ClientPermissions(Map<String, dynamic>.unmodifiable(value));
    }
    if (value is Map) {
      return ClientPermissions(Map<String, dynamic>.unmodifiable(
          value.map((k, v) => MapEntry(k.toString(), v))));
    }
    return empty;
  }

  /// Whether nothing is declared.
  bool get isEmpty => json.isEmpty;

  /// Hosts the app may reach over HTTP(S): `network.http.domains`.
  ///
  /// `*.` in front matches one or more labels. Entries that are not
  /// strings are skipped; an absent list reads as empty.
  List<String> get httpDomains {
    final network = json['network'];
    if (network is! Map) return const [];
    final http = network['http'];
    if (http is! Map) return const [];
    final domains = http['domains'];
    if (domains is! List) return const [];
    return List<String>.unmodifiable(domains.whereType<String>());
  }

  /// The declaration as written.
  Map<String, dynamic> toJson() => json;
}
