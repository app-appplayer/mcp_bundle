# MCP Bundle

A foundational Dart package providing bundle schema, expression language, **standard port contracts**, and a **bundle install / sign / pack pipeline** for the MCP ecosystem. This is the core package other MCP packages depend on.

## Overview

`mcp_bundle` defines:

- **Bundle data models** — `McpBundle` with skills, profiles, knowledge, manifest, UI, flow, fact-graph, and test sections, plus integrity / policy / signing types.
- **Standard Port Catalog** — capability-named contracts (`package:mcp_bundle/ports.dart`) that other MCP packages implement.
- **Bundle storage** — `BundleStoragePort` with file / HTTP / memory adapters, plus repository and resource accessors.
- **Bundle install pipeline** — packing, signing, trust verification, and installation policy.
- **Expression language** — Mustache-style templates with a separated lexer / parser / AST / evaluator.
- **Validator** — schema, reference integrity, and signing integrity checks.

## Standard Port Catalog

The Contract Layer in `package:mcp_bundle/ports.dart`. Each port is a capability-named abstract interface other packages implement.

| Domain | Ports |
|---|---|
| **UI / Form** | `UiPort`, `FormPort`, `FormRendererPort`, `FormTemplatePort` |
| **IO devices** | `IoDevicePort`, `IoStreamPort`, `IoRegistryPort`, `IoPolicyPort`, `IoAuditPort` |
| **Knowledge** | `FactsPort`, `EntitiesPort`, `ClaimsPort`, `EvidencePort`, `CandidatesPort`, `SummariesPort`, `PatternsPort`, `IndexPort`, `RetrievalPort`, `ContextBundlePort`, `KnowledgePorts` (aggregate) |
| **Profile** | `AppraisalPort`, `DecisionPort`, `ExpressionPort`, `ProfileSummariesPort` |
| **Skill** | `SkillRegistryPort`, `SkillRuntimePort` |
| **Ops** | `WorkflowPort`, `PipelinePort`, `RunbookPort`, `RunsPort`, `ScheduleTriggerPort` |
| **Philosophy** | `PhilosophyPort`, `EthosStorePort` |
| **Analysis** | `AnalysisPort`, `AnalysisFunctionPort`, `AnalysisDataSourcePort` |
| **Flow** | `FlowPort` |
| **Shared services** | `LlmPort`, `StoragePort`, `ChannelPort`, `MetricPort`, `MetricsPort`, `EventPort`, `NotificationPort`, `AuditPort`, `ApprovalPort`, `AssetPort`, `McpPort`, `IngestPorts` |

```dart
import 'package:mcp_bundle/ports.dart';

class MyLlmAdapter extends LlmPort {
  @override
  LlmCapabilities get capabilities => const LlmCapabilities.full();

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    // ...
  }
}
```

## Quick Start

```dart
import 'package:mcp_bundle/mcp_bundle.dart';

void main() {
  final bundle = McpBundle.fromJson({
    'manifest': {'id': 'com.example.shop', 'name': 'Shop', 'version': '1.0.0'},
    'organization': {
      'workspaces': [
        {'id': 'sales', 'kind': 'org', 'title': 'Sales', 'memberIds': ['kim']},
      ],
      'members': [
        {
          'kind': 'person',
          'id': 'kim',
          'displayName': 'Kim',
          'accounts': [
            {'source': 'hub', 'uid': 'u_8f3a'},
          ],
        },
      ],
    },
  });

  final result = McpBundleValidator.validate(bundle);
  for (final e in result.errors) {
    print('${e.code} at ${e.location}: ${e.message}');
  }
  final json = bundle.toJson(); // the same shape that came in
}
```

`example/example.dart` is this program; `example/validate_mbd.dart` validates a bundle directory given on the command line.

## Bundle Storage

`BundleStoragePort` abstracts where bundles live. Three built-in adapters:

```dart
final fileStore = FileStorageAdapter(rootDir: '/path/to/bundles');
final httpStore = HttpStorageAdapter(baseUri: Uri.parse('https://example.com/bundles'));
final memStore  = MemoryStorageAdapter();

final repo = BundleRepository(storage: fileStore);
final bundle = await repo.load('my_bundle');
final resources = bundle.resources;          // ui/, assets/, etc.
final uiJson = await resources.readJson('ui/home.json');
```

## Bundle Install / Sign / Pack

A signed `.mcpb` distribution pipeline:

```dart
final packer    = McpBundlePacker();
final signer    = BundleSigner(privateKeyPem: ...);
final installer = McpBundleInstaller(trustStore: TrustStore(...));

final packed   = await packer.pack(bundle);
final signed   = await signer.sign(packed);
final installed = await installer.install(
  signed,
  policy: const InstallPolicy.strict(),
);
```

## Expression Language

Expressions are tokenized, parsed and then evaluated against an
`EvaluationContext`; templates replace each `${...}` with the value of the
expression inside it.

```dart
final evaluator = ExpressionEvaluator(EvaluationContext(variables: {
  'user': {'name': 'John'},
  'ticket': {'number': 42},
}));

Object? eval(String source) =>
    evaluator.evaluate(Parser(Lexer(source).tokenize()).parse()).value;

eval('user.name');                 // 'John'
eval('ticket.number + 1');         // 43

await renderInterpolation(r'Now serving ${ticket.number}', eval);
// 'Now serving 42'
```

## UI Resources

The canonical representation of UI in a bundle is the on-disk `ui/` reserved folder, accessed through `BundleResources` (`bundle.uiResources.list / readJson / ...`). Each `ui/<rel>.json` maps to a `ui://<rel>` MCP resource URI.

The legacy typed UI fields on `UiSection` are deprecated and exist only as a forward-compat round-trip channel for older bundles. New tooling should write under `ui/`.

## Learn more

- **Samples** — runnable examples: [github.com/makemind-academy](https://github.com/makemind-academy)
- **Lessons** — step-by-step courses: [academy.makemind.dev](https://academy.makemind.dev)
- **Magazine** — articles and case studies: [makemind.dev](https://makemind.dev)

## Support

- [Issue Tracker](https://github.com/app-appplayer/mcp_bundle/issues)
- [Discussions](https://github.com/app-appplayer/mcp_bundle/discussions)

## License

MIT — see [LICENSE](LICENSE).
