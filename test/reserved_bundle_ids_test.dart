/// Bundle ids reserved for host capabilities: refused wherever a bundle is
/// created or accepted (validator, loader, installer, writer, packer).
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

void main() {
  const reserved = [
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
  ];
  const notReserved = ['io.foo', 'my_io', 'acme.celm', 'com.example.app'];

  McpBundle bundleWith(String id) => McpBundle(
        manifest: BundleManifest(id: id, name: 'Probe', version: '1.0.0'),
      );

  Map<String, dynamic> jsonWith(String id) => {
        'schemaVersion': '1.0.0',
        'manifest': {'id': id, 'name': 'Probe', 'version': '1.0.0'},
      };

  group('the set', () {
    test('is exactly the twenty host ids, compared on the whole id', () {
      expect(reservedBundleIds, reserved.toSet());
      for (final id in reserved) {
        expect(isReservedBundleId(id), isTrue, reason: id);
      }
      for (final id in notReserved) {
        expect(isReservedBundleId(id), isFalse, reason: id);
      }
    });
  });

  group('McpBundleValidator', () {
    test('INVALID_VALUE at manifest.id for each reserved id', () {
      for (final id in reserved) {
        final result = McpBundleValidator.validate(bundleWith(id));
        final hit = result.errors
            .where((e) => e.location == 'manifest.id')
            .map((e) => e.code);
        expect(hit, [McpValidationCodes.invalidValue], reason: id);
      }
    });

    test('other ids raise nothing at manifest.id', () {
      for (final id in notReserved) {
        final result = McpBundleValidator.validate(bundleWith(id));
        expect(result.errors.where((e) => e.location == 'manifest.id'),
            isEmpty,
            reason: id);
      }
    });
  });

  group('McpBundleLoader', () {
    test('refuses a reserved id', () {
      for (final id in reserved) {
        expect(() => McpBundleLoader.fromJson(jsonWith(id)),
            throwsA(isA<BundleLoadException>()),
            reason: id);
      }
    });

    test('the refusal names manifest.id', () {
      try {
        McpBundleLoader.fromJson(jsonWith('io'));
        fail('expected a refusal');
      } on BundleValidationException catch (e) {
        expect(
            e.errors.whereType<BundleInvalidValueException>().single.fieldPath,
            'manifest.id');
      }
    });

    test('loads an unreserved id', () {
      for (final id in notReserved) {
        expect(McpBundleLoader.fromJson(jsonWith(id)).manifest.id, id);
      }
    });
  });

  group('McpBundleInstaller', () {
    Uint8List pack(String id) {
      final archive = Archive();
      final bytes = utf8.encode(jsonEncode({
        'schemaVersion': '1.0.0',
        'manifest': {
          'id': id,
          'name': 'Probe',
          'version': '1.0.0',
          'schemaVersion': '1.0.0',
          'type': 'application',
          'entryPoint': 'ui.main',
        },
      }));
      archive.addFile(ArchiveFile('manifest.json', bytes.length, bytes));
      return Uint8List.fromList(ZipEncoder().encode(archive)!);
    }

    test('refuses a reserved id and installs nothing', () async {
      final store = MemoryBundleInstallStore();
      await expectLater(
        McpBundleInstaller.installBytes(
          pack('host'),
          store: store,
          runtime: const RuntimeDescriptor(version: '1.0.0'),
          policy: const InstallPolicy(requireIntegrity: false),
        ),
        throwsA(isA<BundleLoadException>()),
      );
      expect(await McpBundleInstaller.listFrom(store), isEmpty);
    });
  });

  group('McpBundleWriter and McpBundlePacker', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('reserved_ids_'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('writeDirectory and writeManifest refuse a reserved id', () async {
      final mbd = '${tmp.path}/a.mbd';
      await expectLater(McpBundleWriter.writeDirectory(bundleWith('io'), mbd),
          throwsA(isA<BundleWriteException>()));
      Directory(mbd).createSync(recursive: true);
      await expectLater(McpBundleWriter.writeManifest(bundleWith('io'), mbd),
          throwsA(isA<BundleWriteException>()));
      expect(File('$mbd/manifest.json').existsSync(), isFalse);
    });

    test('writeDirectory writes an unreserved id', () async {
      final mbd = '${tmp.path}/b.mbd';
      await McpBundleWriter.writeDirectory(bundleWith('io.foo'), mbd);
      expect(File('$mbd/manifest.json').existsSync(), isTrue);
    });

    test('packDirectory refuses a reserved id', () async {
      final mbd = Directory('${tmp.path}/c.mbd')..createSync();
      File('${mbd.path}/manifest.json')
          .writeAsStringSync(jsonEncode(bundleWith('celm').toJson()));
      await expectLater(McpBundlePacker.packDirectory(mbd.path),
          throwsA(isA<BundleWriteException>()));
    });
  });
}
