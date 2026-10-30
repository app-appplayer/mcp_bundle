/// Tool `annotations` and bundle-file references (`${__dirname}`) in a stdio
/// tool's `args` (bundle spec 04 §4.2.1, §4.5.1).
library;

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

McpBundle bundleWithTool(ToolEntry tool) => McpBundle(
      manifest: BundleManifest(
        id: 'acme.kicad',
        name: 'KiCad',
        version: '1.0.0',
      ),
      tools: ToolsSection(tools: [tool]),
    );

ToolEntry mcpTool({
  List<Object?>? args,
  String? command = 'python3',
  String? url,
  String? tool,
}) =>
    ToolEntry(
      name: 'check',
      kind: ToolKind.mcp,
      target: {
        'transport': 'stdio',
        if (command != null) 'command': command,
        if (url != null) 'url': url,
        if (tool != null) 'tool': tool,
        if (args != null) 'args': args,
      },
    );

List<ValidationError> toolErrors(ToolEntry tool) =>
    McpBundleValidator.validate(bundleWithTool(tool))
        .errors
        .where((e) => (e.location ?? '').startsWith('tools.tools[0]'))
        .toList();

void main() {
  group('ToolAnnotations', () {
    test('reads and writes all five fields', () {
      final json = {
        'name': 'drop',
        'kind': 'js',
        'annotations': {
          'title': 'Delete project',
          'readOnlyHint': false,
          'destructiveHint': true,
          'idempotentHint': false,
          'openWorldHint': false,
        },
      };
      final entry = ToolEntry.fromJson(json);
      final a = entry.annotations!;
      expect(a.title, 'Delete project');
      expect(a.readOnlyHint, isFalse);
      expect(a.destructiveHint, isTrue);
      expect(a.idempotentHint, isFalse);
      expect(a.openWorldHint, isFalse);
      expect(entry.toJson()['annotations'], json['annotations']);
    });

    test('an omitted hint stays null and is not written', () {
      final entry = ToolEntry.fromJson({
        'name': 'x',
        'kind': 'js',
        'annotations': {'destructiveHint': true},
      });
      expect(entry.annotations!.readOnlyHint, isNull);
      expect(entry.annotations!.title, isNull);
      expect(entry.toJson()['annotations'], {'destructiveHint': true});
    });

    test('an empty annotations object stays an empty object', () {
      final entry = ToolEntry.fromJson(
          {'name': 'x', 'kind': 'js', 'annotations': <String, dynamic>{}});
      expect(entry.annotations, isNotNull);
      expect(entry.toJson()['annotations'], <String, dynamic>{});
    });

    test('no annotations key: none read, none written', () {
      final entry = ToolEntry.fromJson({'name': 'x', 'kind': 'js'});
      expect(entry.annotations, isNull);
      expect(entry.toJson().containsKey('annotations'), isFalse);
    });

    test('a hint of the wrong type fails when the entry is read', () {
      expect(
          () => ToolEntry.fromJson({
                'name': 'x',
                'kind': 'js',
                'annotations': {'destructiveHint': 'yes'},
              }),
          throwsA(isA<TypeError>()));
    });

    test('copyWith keeps annotations and can replace them', () {
      const entry = ToolEntry(
        name: 'x',
        kind: ToolKind.js,
        annotations: ToolAnnotations(readOnlyHint: true),
      );
      expect(entry.copyWith(description: 'd').annotations!.readOnlyHint,
          isTrue);
      expect(
          entry
              .copyWith(annotations: const ToolAnnotations(title: 'T'))
              .annotations!
              .title,
          'T');
    });

    test('survives the bundle round trip', () {
      final bundle = bundleWithTool(const ToolEntry(
        name: 'drop',
        kind: ToolKind.js,
        annotations:
            ToolAnnotations(destructiveHint: true, title: 'Delete project'),
      ));
      final again = McpBundle.fromJson(
          jsonDecode(jsonEncode(bundle.toJson())) as Map<String, dynamic>);
      expect(again.tools!.tools.single.annotations!.destructiveHint, isTrue);
      expect(again.tools!.tools.single.annotations!.title, 'Delete project');
    });

    group('packing', () {
      late Directory tmp;
      setUp(() => tmp = Directory.systemTemp.createTempSync('annotations_'));
      tearDown(() => tmp.deleteSync(recursive: true));

      test('McpBundlePacker keeps annotations in the packed manifest',
          () async {
        final bundle = bundleWithTool(const ToolEntry(
          name: 'drop',
          kind: ToolKind.js,
          annotations: ToolAnnotations(
            destructiveHint: true,
            readOnlyHint: false,
            title: 'Delete project',
          ),
        ));
        final mbd = Directory('${tmp.path}/a.mbd')..createSync();
        File('${mbd.path}/manifest.json')
            .writeAsStringSync(jsonEncode(bundle.toJson()));

        final bytes = await McpBundlePacker.packDirectory(mbd.path,
            computeIntegrity: true);
        final manifest = ZipDecoder()
            .decodeBytes(bytes)
            .files
            .firstWhere((f) => f.name == 'manifest.json');
        final tool = (jsonDecode(utf8.decode(manifest.content as List<int>))
            as Map<String, dynamic>)['tools']['tools'][0] as Map;
        expect(tool['annotations'], {
          'destructiveHint': true,
          'readOnlyHint': false,
          'title': 'Delete project',
        });
      });
    });
  });

  group('bundleArgIssue', () {
    test('accepts bundle-file references', () {
      for (final arg in [
        r'${__dirname}/assets/server.py',
        r'--config=${__dirname}/a/b.json',
        r'${__dirname}/server.py',
        r'-c${__dirname}/x',
      ]) {
        expect(bundleArgIssue(arg), isNull, reason: arg);
      }
    });

    test('an element without a dollar-brace is not looked at', () {
      for (final arg in ['-y', 'pkg', '/usr/bin/x', r'$HOME', '..', '']) {
        expect(bundleArgIssue(arg), isNull, reason: arg);
      }
    });

    test('refuses everything else', () {
      for (final arg in [
        r'${__dirname}',
        r'${__dirname}/',
        r'${__dirname}/../x',
        r'${__dirname}/a/../x',
        r'${__dirname}/a/./b',
        r'${__dirname}//a',
        r'${__dirname}/a//b',
        r'${__dirname}/a/',
        r'${__dirname}\a',
        r'${__dirname}/a\b',
        r'x/${__dirname}/a',
        r'x\${__dirname}/a',
        r'${__dirname}/a${__dirname}/b',
        r'${__dirname}${__dirname}/a',
        r'${HOME}/a',
        r'${user_config.k}',
        r'--x=${HOME}',
        r'${__dirname}x/a',
        r'${__dirnam}/a',
        '\${__dirname}/a\u0000b',
      ]) {
        expect(bundleArgIssue(arg), isNotNull, reason: arg);
      }
    });
  });

  group('resolveBundleArg', () {
    test('replaces the token with the directory', () {
      expect(resolveBundleArg(r'${__dirname}/assets/server.py', '/apps/kicad'),
          '/apps/kicad/assets/server.py');
      expect(
          resolveBundleArg(r'--config=${__dirname}/a/b.json', '/apps/kicad'),
          '--config=/apps/kicad/a/b.json');
    });

    test('uses the given separator for the path part', () {
      expect(
          resolveBundleArg(r'${__dirname}/assets/server.py', r'C:\apps\kicad',
              separator: r'\'),
          r'C:\apps\kicad\assets\server.py');
    });

    test('leaves an element without a reference as it is', () {
      expect(resolveBundleArg('-y', '/apps/kicad'), '-y');
    });

    test('throws FormatException for a refused form', () {
      expect(() => resolveBundleArg(r'${__dirname}/../x', '/apps/kicad'),
          throwsFormatException);
      expect(() => resolveBundleArg(r'${HOME}/x', '/apps/kicad'),
          throwsFormatException);
    });

    test('trailing separators on the directory are dropped', () {
      expect(resolveBundleArg(r'${__dirname}/a', '/apps/k/'), '/apps/k/a');
      expect(resolveBundleArg(r'${__dirname}/a', '/apps/k//'), '/apps/k/a');
      expect(
          resolveBundleArg(r'${__dirname}/a', r'C:\apps\k\', separator: r'\'),
          r'C:\apps\k\a');
      expect(resolveBundleArg(r'${__dirname}/a', '/'), '/a');
    });

    test('an empty directory is refused for a reference only', () {
      expect(() => resolveBundleArg(r'${__dirname}/a', ''),
          throwsArgumentError);
      expect(resolveBundleArg('-y', ''), '-y');
    });

    test('a resolved element stays under the directory', () {
      final out = resolveBundleArg(r'${__dirname}/a/b', '/apps/kicad');
      expect(out.startsWith('/apps/kicad/'), isTrue);
      expect(out.contains('..'), isFalse);
    });
  });

  group('McpBundleValidator on a stdio tool', () {
    test('accepts bundle-file references and plain argv', () {
      expect(
          toolErrors(mcpTool(args: [
            r'${__dirname}/assets/server.py',
            r'--config=${__dirname}/a/b.json',
            '-y',
            'pkg',
          ])),
          isEmpty);
    });

    test('INVALID_VALUE at the offending args element', () {
      final errors = toolErrors(mcpTool(args: [
        '-y',
        r'${__dirname}/../x',
        r'${HOME}/a',
      ]));
      expect(errors.map((e) => e.location), [
        'tools.tools[0].target.args[1]',
        'tools.tools[0].target.args[2]',
      ]);
      expect(errors.map((e) => e.code).toSet(),
          {McpValidationCodes.invalidValue});
    });

    test('the token is refused in command, url and tool', () {
      final errors = toolErrors(mcpTool(
        command: r'${__dirname}/bin/run',
        url: r'${__dirname}/x',
        tool: r'${__dirname}/y',
      ));
      expect(errors.map((e) => e.location).toSet(), {
        'tools.tools[0].target.command',
        'tools.tools[0].target.url',
        'tools.tools[0].target.tool',
      });
    });

    test('another dollar-brace in command, url or tool is left alone', () {
      expect(
          toolErrors(mcpTool(
            command: r'${PYTHON}',
            url: r'https://example.com/${id}',
            tool: r'${name}',
          )),
          isEmpty);
    });

    test('args that are not strings are left alone', () {
      expect(toolErrors(mcpTool(args: [1, null, true])), isEmpty);
    });

    test('other kinds are not checked', () {
      const js = ToolEntry(
        name: 'check',
        kind: ToolKind.js,
        target: {
          'entry': 'tools/a.js',
          'fn': 'a',
          'args': [r'${HOME}/a'],
        },
      );
      expect(toolErrors(js), isEmpty);
    });
  });

  group('McpBundleLoader', () {
    test('an accepted reference loads', () {
      final json = bundleWithTool(
              mcpTool(args: [r'${__dirname}/assets/server.py']))
          .toJson();
      final bundle = McpBundleLoader.fromJson(json);
      expect(bundle.tools!.tools.single.target['args'],
          [r'${__dirname}/assets/server.py']);
    });
  });
}
