/// Bundle ids reserved for host capabilities.
///
/// A bundle's tools are named `<manifest.id>.<verb>`, the same place a
/// host capability's tools occupy. A bundle that took one of these ids
/// would shadow the capability, and a host registry replaces a later
/// registration of the same name without an error. A new host capability
/// adds its id here.
library;

/// The reserved ids. Compared against the whole id: `io.foo` is not reserved.
const Set<String> reservedBundleIds = {
  'browser',
  'form',
  'ingest',
  'io',
  'fs',
  'db',
  'secure',
  'secret',
  'channel',
  'canvas',
  'analysis',
  'celm',
  'kv',
  'mcp',
  'bk',
  'host',
  'studio',
  'workbench',
  'hub',
  'approval',
};

/// Whether [id] is one of [reservedBundleIds].
bool isReservedBundleId(String id) => reservedBundleIds.contains(id);

/// The message used wherever a reserved id is refused.
String reservedBundleIdMessage(String id) =>
    'Bundle id "$id" is reserved for a host capability';
