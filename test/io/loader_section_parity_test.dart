import 'dart:convert';
import 'dart:io';

import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

Map<String, dynamic> _json() => {
      'schemaVersion': '1.0.0',
      'manifest': {'id': 'test.bundle', 'name': 'Test', 'version': '1.0.0'},
      'behavior': {
        'schemaVersion': '1.0.0',
        'definitions': [
          {
            'id': 'process.one',
            'name': 'Process one',
            'steps': [
              {'id': 's1', 'do': {'tool': 'run'}},
            ],
          },
        ],
      },
      'runbooks': {
        'runbooks': [
          {'id': 'rb1', 'name': 'Runbook', 'steps': []},
        ],
      },
    };

void main() {
  group('McpBundleLoader section parity', () {
    test('fromJson hands over the behavior section', () {
      final bundle = McpBundleLoader.fromJson(_json());
      expect(bundle.behavior, isNotNull);
      expect(bundle.behavior!.definitions.single.id, 'process.one');
      expect(bundle.extensions.containsKey('_unmodeledTopLevel'), isFalse);
    });

    test('loadFile and loadDirectory keep behavior', () async {
      final dir = await Directory.systemTemp.createTemp('loader_parity_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/manifest.json')
        ..writeAsStringSync(jsonEncode(_json()));

      final fromFile = await McpBundleLoader.loadFile(file.path);
      final fromDir = await McpBundleLoader.loadDirectory(dir.path);
      expect(fromFile.behavior?.definitions, hasLength(1));
      expect(fromDir.behavior?.definitions, hasLength(1));
    });

    test('every section the model reads is the same through the loader', () {
      final json = _json();
      final viaLoader = McpBundleLoader.fromJson(json).toJson();
      final viaModel = McpBundle.fromJson(json).toJson();
      for (final key in McpBundle.knownTopLevelKeys) {
        expect(viaLoader[key], viaModel[key], reason: 'section "$key"');
      }
    });

    test('a key the model does not know is kept and reported', () {
      final json = _json()..['futureSection'] = {'a': 1};
      final bundle = McpBundleLoader.fromJson(json);
      final unmodeled =
          bundle.extensions['_unmodeledTopLevel'] as Map<String, dynamic>;
      expect(unmodeled['futureSection'], {'a': 1});
      final warnings = bundle.extensions['_loadWarnings'] as List<dynamic>;
      expect(warnings.join('\n'), contains('futureSection'));
    });
  });
}
