/// Bundle-file references in a stdio tool's `args`.
///
/// A `kind: mcp` stdio tool names a file the bundle carries with
/// `${__dirname}`, the directory the bundle is installed in:
/// `<option>${__dirname}/<path>`. These helpers are textual; whether the
/// file exists and whether its real path stays inside the directory is the
/// host's check when it starts the process.
library;

/// The token standing for the directory the bundle is installed in.
const String bundleDirToken = r'${__dirname}';

/// Why [arg] is not an acceptable `args` element, or null when it is.
///
/// An element without `${` is not a reference and is always acceptable.
String? bundleArgIssue(String arg) {
  if (!arg.contains(r'${')) return null;

  final at = arg.indexOf(bundleDirToken);
  if (at < 0) {
    return r'only ${__dirname} is defined; any other ${ is reserved';
  }
  final rest = arg.replaceFirst(bundleDirToken, '');
  if (rest.contains(r'${')) {
    return r'${__dirname} appears once and no other ${ is allowed';
  }

  final option = arg.substring(0, at);
  if (option.contains('/') || option.contains(r'\')) {
    return r'text before ${__dirname} must not contain a path separator';
  }

  final after = arg.substring(at + bundleDirToken.length);
  if (!after.startsWith('/')) {
    return r'${__dirname} must be followed by "/" and a relative path';
  }
  final path = after.substring(1);
  if (path.isEmpty) {
    return r'${__dirname}/ needs a path after it';
  }
  if (path.contains(r'\') || path.contains('\u0000')) {
    return 'path must use "/" and contain no NUL';
  }
  for (final segment in path.split('/')) {
    if (segment.isEmpty || segment == '.' || segment == '..') {
      return 'path segments must not be empty, "." or ".."';
    }
  }
  return null;
}

/// Rewrites [arg] with the token replaced by [bundleDir].
///
/// [bundleDir] is the absolute installed directory; trailing separators are
/// dropped. [separator] is the platform's and is used for the path part. An
/// element without a reference is returned as it is. Throws [FormatException]
/// when [bundleArgIssue] finds a problem and [ArgumentError] when a reference
/// meets an empty [bundleDir] (it would resolve to the filesystem root).
String resolveBundleArg(
  String arg,
  String bundleDir, {
  String separator = '/',
}) {
  final issue = bundleArgIssue(arg);
  if (issue != null) throw FormatException(issue, arg);
  final at = arg.indexOf(bundleDirToken);
  if (at < 0) return arg;
  if (bundleDir.isEmpty) {
    throw ArgumentError.value(bundleDir, 'bundleDir', 'must not be empty');
  }
  var dir = bundleDir;
  while (dir.endsWith('/') || dir.endsWith(separator)) {
    dir = dir.substring(0, dir.length - 1);
  }
  final path = arg.substring(at + bundleDirToken.length + 1);
  return '${arg.substring(0, at)}$dir$separator'
      '${path.replaceAll('/', separator)}';
}
