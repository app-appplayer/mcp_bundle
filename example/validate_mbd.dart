// Validates a bundle on disk: `dart run example/validate_mbd.dart <dir>`
// where `<dir>` holds a `manifest.json`. The example prints what it found.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:mcp_bundle/mcp_bundle.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    print('usage: dart run example/validate_mbd.dart <bundle directory>');
    exit(64);
  }
  final raw = await File('${args.first}/manifest.json').readAsString();
  final bundle = McpBundle.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  final result = McpBundleValidator.validate(bundle);
  print('valid: ${result.isValid}');
  print('errors (${result.errors.length}):');
  for (final e in result.errors) {
    print('  $e');
  }
  print('warnings (${result.warnings.length}):');
  for (final w in result.warnings) {
    print('  $w');
  }
}
