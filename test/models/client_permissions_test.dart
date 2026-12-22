// Device and client permissions (bundle spec 02 §2.3.2).
//
// The manifest's `permissions` declaration is read and written back as
// written; `httpDomains` is the network list a host checks requests
// against. A manifest that declares nothing reads and writes as before.

import 'dart:convert';

import 'package:mcp_bundle/mcp_bundle.dart';
import 'package:test/test.dart';

Map<String, dynamic> _manifest([Object? permissions]) => {
      'id': 'com.example.weather',
      'name': 'Weather',
      'version': '1.0.0',
      if (permissions != null) 'permissions': permissions,
    };

void main() {
  group('ClientPermissions', () {
    test('reads network.http.domains', () {
      final m = BundleManifest.fromJson(_manifest({
        'network': {
          'http': {
            'domains': ['api.example.com', '*.example.org']
          }
        }
      }));
      expect(m.permissions.httpDomains, ['api.example.com', '*.example.org']);
      expect(m.permissions.isEmpty, isFalse);
    });

    test('absent declaration is empty and stays out of JSON', () {
      final m = BundleManifest.fromJson(_manifest());
      expect(m.permissions.isEmpty, isTrue);
      expect(m.permissions.httpDomains, isEmpty);
      expect(m.toJson().containsKey('permissions'), isFalse);
    });

    test('round-trips fields this package does not read', () {
      final declared = {
        'network': {
          'http': {
            'domains': ['api.example.com']
          }
        },
        'file': {
          'read': {
            'paths': ['./data'],
            'extensions': ['json']
          }
        },
        'system': {
          'info': ['platform']
        },
      };
      final m = BundleManifest.fromJson(_manifest(declared));
      final again = BundleManifest.fromJson(
          jsonDecode(jsonEncode(m.toJson())) as Map<String, dynamic>);
      expect(again.toJson()['permissions'], declared);
      expect(again.permissions.httpDomains, ['api.example.com']);
    });

    test('malformed shapes read as no domains, never throw', () {
      for (final bad in <Object>[
        'network',
        [1, 2],
        {'network': 'http'},
        {
          'network': {'http': 'x'}
        },
        {
          'network': {
            'http': {'domains': 'api.example.com'}
          }
        },
      ]) {
        final m = BundleManifest.fromJson(_manifest(bad));
        expect(m.permissions.httpDomains, isEmpty, reason: '$bad');
      }
    });

    test('non-string domain entries are skipped', () {
      final m = BundleManifest.fromJson(_manifest({
        'network': {
          'http': {
            'domains': ['a.example.com', 3, null, 'b.example.com']
          }
        }
      }));
      expect(m.permissions.httpDomains, ['a.example.com', 'b.example.com']);
    });

    test('copyWith replaces and keeps the declaration', () {
      final m = BundleManifest.fromJson(_manifest({
        'network': {
          'http': {
            'domains': ['a.example.com']
          }
        }
      }));
      expect(m.copyWith(name: 'W').permissions.httpDomains, ['a.example.com']);
      final replaced = m.copyWith(
          permissions: const ClientPermissions({
        'network': {
          'http': {
            'domains': ['b.example.com']
          }
        }
      }));
      expect(replaced.permissions.httpDomains, ['b.example.com']);
    });

    test('loads from a whole bundle', () {
      final bundle = McpBundle.fromJson({
        'manifest': _manifest({
          'network': {
            'http': {
              'domains': ['api.example.com']
            }
          }
        }),
      });
      expect(bundle.manifest.permissions.httpDomains, ['api.example.com']);
      final manifest = bundle.toJson()['manifest'] as Map<String, dynamic>;
      expect(manifest['permissions'], isNotNull);
    });
  });
}
