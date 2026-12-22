## [0.4.17] - 2026-12-22

### Added
- `BundleManifest.permissions` (`ClientPermissions`): the device and client permissions the app asks the host for, in the shape of the UI DSL page declaration (spec `02_Manifest.md` §2.3.2). `httpDomains` reads `network.http.domains`; the whole declaration is kept and written back as read, so fields this package does not read survive a round trip. Omitted from JSON when empty, so existing manifests read and write as before. Hosts that read `manifest.json` themselves for the domain list can read `manifest.permissions.httpDomains` instead.

## [0.4.16] - 2026-12-02 - Integer literals are integers

### Fixed
- An integer literal in an expression is an `int` and a decimal literal a `double` (spec `11_Expression.md` §11.2). The lexer read every number as a `double`, so `ticket.number + 1` gave `43.0`, an interpolated `${n + 1}` printed `43.0`, `join` / `json` / `format` wrote `1.0,2.0`, and `"ha" * 3` threw. Arithmetic keeps the type: `+ - * % **` on two `int`s return an `int`, `/` returns a `double`. Values compare equal as before (`43 == 43.0`); what changes is the written form and code that cast a result to `double`.

## [0.4.15] - 2026-12-02 - Installer errors stay inside its try, README expression example

### Fixed
- `McpBundleInstaller` awaits the install it hands a download to inside its `try`, so an install failure there is reported the way the method promises instead of escaping it.
- README «Expression Language» shows the published API — `Lexer` → `Parser` → `ExpressionEvaluator(EvaluationContext)` and `renderInterpolation` with `${...}`. The example it replaced called a constructor and a string overload that do not exist and a mustache syntax the package does not implement.
- README links to samples, lessons and the magazine.

## [0.4.14] - 2026-11-08 - Organization members carry their sign-in accounts

### Added
- `OrgMember.accounts` (`OrgAccount[]` — `{source, uid}`): the outside accounts a person signs in with to be this member (`source` names the identity source, `uid` the subject it names the person by). An account is login proof, not identity; the member `id` stays the identity. Omitted from JSON when empty, so existing bundles read and write as before. Spec: `03_Sections.md` §3.19.
- Validation: an account with an empty `source` or `uid`, `accounts` on an `agent` member, and one `{source, uid}` on two members are errors.
- Scales: `SkillModule.scales` (the skill's scales as JSON — `scaleId`, `dimension`, `unit`, `bands[{label, min, max, level?, words?}]`), `ProfileDefinition.scales` (`{scaleId: level}`, the resolution the profile's agent speaks each scale at), both omitted from JSON when empty; validation: a scale needs a unique `scaleId`, a `dimension`, and bands with a label and `min <= max`; a profile level must be `>= 0`. Spec: `03_Sections.md` §3.5 `Scale`, §3.8.
- `EvidenceFragment.values` (measured values by dimension, empty by default) and `ScaleAwareEvidencePort` (`extractFragmentsOnScales(content, mimeType, scales)`), an optional interface beside `EvidencePort`: a host checks for it with `is`; existing implementers are unaffected. Spec: `09_Port_Catalog.md`.
- `AnalysisParameterSchema.required` and `isRequired`: whether a caller must pass a parameter. `false` marks one only some methods read or that the function fills itself; `null` keeps the earlier rule (required when no default is declared), so existing functions behave as before. Serialized only when set.

### Changed (dependency)
- `archive` is accepted from 3.6.0 up to and excluding 5.0.0 (it was `^3.6.0`). The packer no longer sets the per-entry `compress` flag, which archive 4 removed; deflate is the default on both majors, so a packed `.mcpb` is byte-identical. Tested on archive 3.6.1 and 4.6.0. A host that still pins archive 3.x resolves as before; one on archive 4 can now take this release.

## [0.4.13] - 2026-11-01 - Organization section, loader keeps `behavior`

### Fixed
- `McpBundleLoader` (`fromJson`, `loadFile`, `loadDirectory`, `loadStore`) passed no `behavior` section on to the bundle, so a bundle read from disk had `bundle.behavior == null` while `McpBundle.fromJson` kept it. The loader now parses and hands over `behavior`. A `behavior` or `organization` section with a malformed shape is now reported as a section error like every other section (it was dropped before).
- A top-level key the model does not recognise is still kept under `extensions._unmodeledTopLevel`, and its name is now also added to `_loadWarnings`.

### Added
- `OrganizationSection` (`organization`): `workspaces` (id, kind, title, locale, timezone, parentId, leadMemberId, memberIds, shares `{to, kinds?}`, archivedAt, createdAt, presentation), `members` (person or agent; agents point at an `agents` definition by `agentId` and at a host-held credential by `credentialRef`), `tasks` (oneOff, recurring with `schedule`, sustained) and `triggers` (`on {event, when?}` starts a `process` or a `task`). Definitions only. Omitted from JSON when absent, so bundles without it read and write as before. Spec: `03_Sections.md` §3.19.
- `BehaviorStepDef.assignee` and `BehaviorStepDef.gate` (`BehaviorGate`: `kind` `approval|philosophy|quality`, `approvers`), both optional and omitted from JSON when absent.
- `McpBundle.knownTopLevelKeys`: the single list of recognised top-level keys, shared by `McpBundle.fromJson` and the loader.
- Validation: the `organization` section (unique ids, required fields, enum values, references inside the section, a parent cycle among the bundle's own workspaces, a recurring task without `schedule.cron`, empty share `kinds`) and `gate.kind` are errors; an `agentId`, `skillIds`, process start target, `assignee` or approver that does not resolve is a warning, because the definition may live in a shared pool bundle.

## [0.4.12] - 2026-10-25

### Changed — reserved host ids
- `manifest.id` equal to a host capability id is refused: `browser`, `form`,
  `ingest`, `io`, `fs`, `db`, `secure`, `secret`, `channel`, `canvas`,
  `analysis`, `celm`, `kv`, `mcp`, `bk`, `host`, `studio`, `workbench`, `hub`,
  `approval`. A bundle's tools are named
  `<id>.<verb>`, the place a capability's tools occupy; a bundle with one of
  these ids would shadow them. The whole id is compared (`io.foo` is a
  different name). The validator reports `INVALID_VALUE` at `manifest.id`;
  `McpBundleLoader` records `BundleInvalidValueException`;
  `McpBundleInstaller` throws `BundleFormatException`; `McpBundleWriter` and
  `McpBundlePacker` throw `BundleWriteException`.

### Added
- `renderInterpolation`, `renderInterpolatedValue` and `singleInterpolationExpression`: `${...}` interpolation over any evaluator callback (bundle spec 11 §11.7). A string that is exactly one `${...}` keeps the value's type inside maps and lists; `\$` is a literal dollar sign; a failing expression renders as the empty string. The skill runtime and the behavior engine use them, so both apply one rule.
- `parseJsonValue` and the built-in `parseJson` now read JSON with `dart:convert` and remove one surrounding code fence (a model often answers inside one). Text that is not valid JSON fails the evaluation instead of coming back as `null` or a half-read value; `null` still returns `null`. Bundle spec 11 §11.5 describes it.
- `SkillResult.output`: the value an `output` step returned (bundle spec 03
  §3.5.1). Optional, omitted from the JSON form when null, so existing results
  decode and encode unchanged. The spec also now defines skill procedure steps
  (flow, `branch`, `loop`, `output`, `isError`) and its `prompt` example uses
  the `prompt` key the runtime reads.
- Knowledge statement fields (bundle spec 09 §9.1.2.1): `statementKindKey`
  (`statementKind`), `statementVerbatimKey`, `statementEmphasisKey`, the
  `statementKinds` set (`decision`, `task`, `question`, `state`, `fact`,
  `insight`) and the readers `statementKindOf`, `isVerbatimStatement`,
  `isEmphasizedStatement`. A convention for `FactRecord.content`; nothing is
  required of existing facts, and `content.kind` is deliberately not read.
- `EvidenceFragment.verbatim`, `emphasis` and `entityHints` (optional, default
  `false`, `false`, empty): a structured evidence extractor marks a unit that
  is the source's exact words, one the source stressed, and the names it is
  about. Existing constructions and `EvidencePort` implementations are
  unaffected.
- Tool `annotations` (bundle spec 04 §4.2.1): `ToolEntry.annotations` is a
  `ToolAnnotations` with `title` and the MCP hints `readOnlyHint`,
  `destructiveHint`, `idempotentHint`, `openWorldHint`. Optional; omitted from
  the JSON form when null, so existing bundles decode and encode unchanged.
  Packing no longer drops it from `manifest.json`.
- Bundle files in a stdio tool (bundle spec 04 §4.5.1): an element of a
  `kind: mcp` tool's `target.args` may be `<option>${__dirname}/<path>`, a
  file the bundle carries. The validator reports `INVALID_VALUE` at
  `tools.tools[i].target.args[j]` for a form that is not accepted (a path that
  leaves the bundle, any other `${`) and when the token is in `command`, `url`
  or `tool`. `bundleDirToken`, `bundleArgIssue(arg)` and
  `resolveBundleArg(arg, bundleDir, {separator})` are the textual helpers;
  the host checks that the file exists and stays inside the directory.
  `resolveBundleArg` drops trailing separators on the directory and refuses an
  empty one.
- `reservedBundleIds` and `isReservedBundleId(id)`.
- `JudgedConclusion.pack` and `packVersion` — the domain pack a judgment
  was made with. Optional; omitted from the JSON form when null, so
  existing records decode and encode unchanged.

## [0.4.11] - 2026-10-09

### Changed — tool `kind` is required (bundle spec 04 §4.2)
- The spec now states what the validator already enforced: every tool
  declares `kind`; an omitted or unrecognized value is rejected, never read
  as `host`. The error names all five kinds (`host/mcp/cloud/js/ts`).

### Added — access rights (bundle spec 02 §2.3.1, 04 §4.2)
- `BundleManifest.accessRights` — who may use which part of the app: the
  rights the bundle's tools are gated by. `AccessRight` with `id`, `label`
  and `description` by language tag, `risk` (`AccessRisk`: read · write ·
  danger) and `default` (`AccessDefault`: none · member · admin; absent =
  none). Distinct from the UI DSL's device and client permissions.
- `ToolEntry.accessRight` — the right a caller must hold to invoke the
  tool; absent = the implicit `use` right only (`implicitUseAccessRight`).
  `ToolEntry.scoped` — the tool's records belong to the caller's unit; the
  host attaches and filters by it.
- Validation: access right ids unique, lowercase dotted and not `use`; a
  label; a known risk and default; a tool's `accessRight` must be declared
  in `manifest.accessRights` (`UNKNOWN_REFERENCE`).
- A bundle that declares no access rights reads and validates as before.

## [0.4.10] - 2026-09-03

This release carries two additions: the analysis contract gains the fields
below, and `CelmPort` joins the port set. Both are additive.

### Added — `CelmPort`
- `CelmPort` — a guarded local execution loop over structured state:
  `execute` · `cancel` · `observe` · `progress` · `explain` · `resume` ·
  `standalone`, with `StubCelmPort`. Implemented by `mcp_celm`.
- `execute` takes a `CelmGoalRef` — a goal id the surface pack defines,
  plus parameters. It does not accept a goal definition.
- `execute` returns a `CelmRunHandle`, so a caller has the run id before
  the outcome and can call `progress` or `cancel` on it. `CelmProgress`
  carries the outcome once a run has ended, so a caller holding only the
  id can read the result.
- Four outcomes: `CelmCompleted` · `CelmEscalated` · `CelmCancelled` ·
  `CelmRefused` (`goalUnknown` · `goalUnsatisfiable` · `notPermitted` ·
  `regimeViolation` · `stepUnknown`).
- `CelmObserveRequest` carries scope **and** depth; `CelmObservation`
  carries a descriptor **and** a coverage statement, so an absent field
  inside an examined scope is distinguishable from one nobody looked for.
  `CelmDepth` is ordered (`satisfies`).
- `CelmDigest` — what an escalation hands a planner: the fields the
  blocked check reads, the coverage and the knowledge attached to it.
- `CelmConclusion` as two types, `ObservedConclusion` and
  `JudgedConclusion`. An observation carries no confidence; a judgment
  names its reasoner, its premises and whether that reasoner ran remotely.
  `CelmConclusion.fromJson` dispatches on `provenance`; each subtype's
  factory refuses a record whose provenance is not its own.
- `CelmResumption` as `ResumeAt` · `ResumeWith` · `Abandon`.
- Every type that crosses the port has `toJson`/`fromJson`. Decoding
  refuses unknown enum names, missing required fields and missing or
  mismatched provenance (`celm.unknown_value` · `celm.missing_field` ·
  `celm.provenance_mismatch`); nothing is coerced to a default.

### Added — analysis
- `AnalysisStep.id` and `AnalysisStep.resultKey` (`id ?? function`).
- `AnalysisStep.input` and `AnalysisStepInput` — a step reads a named
  result field of an earlier step. The source step must run earlier.
- `AnalysisStep.transforms` — transforms applied to one step's data.
- `AnalysisOutputDef.from` and `AnalysisOutputDef.sourceKey`
  (`from ?? name`).
- `AnalysisOutputDef.field` and `AnalysisOutputDef.indexField` — the
  result field an artifact is built from, and the field that indexes it.
- `AnalysisArtifactProvenance.jobId`.
- `AnalysisFunctionInfo.results` and `AnalysisResultSchema` — result field
  name, type, element type and unit.
- `AnalysisInputSource.columnAliases` — renames a source's columns as they
  are read.
- `AnalysisInputSource.merge` and `AnalysisSourceMerge` (`append` |
  `join`). `join` aligns a source onto the first by nearest `_timestamp`
  and contributes columns.
- `AnalysisActor` — id, role and groups.
- `AnalysisPort.listJobs`, `cancelJob`, `deleteSpec` and `listFunctions`.
- `AnalysisError.toString()` — code, message and step.

All new fields are optional and fall back to the previous behaviour;
specs and artifacts serialized before this release parse unchanged. Every
`AnalysisPort` method takes an optional `AnalysisActor`; callers are
unaffected, implementations widen their overrides.

## [0.4.9] - 2026-08-02 - Bundle files behind a port (web install)

### Added
- `BundleFileStore` — the contents of one bundle as a port (`read` ·
  `exists` · `write` · `delete` · `list`), with `FileBundleFileStore`
  (unchanged filesystem behaviour) and `MemoryBundleFileStore`.
- `BundleInstallStore` / `BundleStagingArea` — where installed bundles
  live, as a port. `FileBundleInstallStore` keeps exactly what shipped
  before (staging directory, `rename` commit, exclusive `.lock`);
  `MemoryBundleInstallStore` is the reference for stores that have
  neither rename nor file locks.
- `McpBundle.store` + `McpBundle.fileStore` — a bundle can name where its
  files are without naming a filesystem path. `directory` stays and still
  works; when both are set the store wins.
- `McpBundleLoader.loadStore` — the store-shaped counterpart to
  `loadDirectory`. Asset `contentRef`s stay relative (there is no
  absolute path to rewrite them to).
- `McpBundleInstaller` `store:` parameter on `installBytes` /
  `installFile` / `installDirectory` / `installUrl`, plus `listFrom` and
  `uninstallFrom`. `installRoot:` is now optional rather than required —
  every existing call site is unaffected, and passing neither is an
  `ArgumentError`.
- `InstalledBundle.files` — the installed bundle's file surface, so
  callers stop having to treat `installPath` as something they can open.

Together these let a host with no filesystem (a browser) install and read
bundles through storage it supplies. Desktop and mobile behaviour is
unchanged: omit `store` and the filesystem implementations are used.

### Fixed
- `McpBundleMutator.mutate` probed the bundle directory *before* joining
  the mutex, so a caller's queue position depended on when that probe
  resolved rather than on when the call was issued — the documented FIFO
  ordering held only by luck and inverted under load. The check now runs
  inside the protected body.

## [0.4.8] - 2026-07-14 - AnalysisSourceType.synthetic

### Added
- `AnalysisSourceType.synthetic` — simulation/Monte-Carlo generators register
  as data sources, so synthetic data flows the same analysis pipeline as
  measured data.

## [0.4.7] - 2026-07-13 - installFile .mcpb enforcement + server type / ts tool kind

### Added
- `BundleType.server` — a bundle served as a live MCP server rather than
  installed (MCP Serving); consumers reach it via `connectServer`.
- `ToolKind.ts` — compiled real-code tool (`target: {entry, fn}`), built and
  executed by the serving runtime; hosts treat it as declaration-only.
  Previously both values normalized to `unknown` through the canonical packer.

### Changed
- `McpBundleInstaller.installFile` now accepts `.mcpb` only, to reject
  mislabeled archives (`BundleReadException`). `.mbd/` directories:
  `installDirectory`, unchanged.

## [0.4.6] - 2026-07-09 - EthosStoreDelete capability interface + KvStoragePort.keys(prefix:) doc

### Added
- **`EthosStoreDelete`** — a new, **separate** optional-deletion capability interface: `Future<void> deleteEthos(String id)` (idempotent — no-op if absent; clears the active pointer when the deleted id was active). Consumers detect support with `store is EthosStoreDelete`. Enables ops workspace `purge` to clear a deleted org's charter ethos, which previously orphaned in the store.
- Kept **out of `EthosStorePort`** deliberately. Adding a member to `EthosStorePort` would be **breaking** for every implementer — Dart `implements` requires each interface member even with a default body (verified) — and because `EthosStorePort` is re-exported by `mcp_philosophy` / `mcp_knowledge` / `flowbrain`, that break would cascade a republish through most of the package graph (`mcp_io`, `mcp_channel`, …) and everything Studio consumes. A separate interface is **additive**: `EthosStorePort`'s contract is untouched, nothing existing breaks, only opt-in adapters implement it (see `mcp_philosophy` `KvEthosStoreAdapter`).
- **DEFERRED-BREAKING (recorded):** when the next genuinely-breaking `mcp_bundle` change is batched, `deleteEthos` may be folded into `EthosStorePort` as a required member and this capability interface retired — paying the re-export cascade once.

### Changed
- `KvStoragePort.keys({prefix})` dartdoc clarified: `prefix` is a string prefix (`startsWith`), not a directory path. Doc-only — no API/behavior change. (Folded in from the earlier prepared-but-unpublished 0.4.6 doc bump; both changes ship as this single 0.4.6.)

## [0.4.5] - 2026-06-25 - Datastore port contracts (additive)

### Added
- `datastore_port.dart` — the data-interface port contracts: `DatasourceAdapter`
  base + `FsAdapter` (`fs.*`) / `DbAdapter` (`db.*`) family contracts, plus the
  `FsEntry` / `FsStat` / `DbRow` / `DbStatement` DTOs and `DatastoreException`.
  Exported from the `ports.dart` catalogue. Implementations live in the
  datastore capability packages. Purely additive — no existing contract changed.

## [0.4.4] - 2026-06-23 - Ethos fromJson field-named validation + Prohibition.forbiddenPatterns

### Added
- **`Prohibition.forbiddenPatterns` (`List<String>`, optional, default empty)** — literal patterns whose case-insensitive presence in a proposed output/action deterministically marks the prohibition violated. The `statement` is NL prose that a headless rule engine cannot soundly judge (semantic match needs an LLM — a host seam); `forbiddenPatterns` is the deterministic, LLM-free enforcement hook an author / LLM declares (banned term, secret marker, command, …). Additive: round-trips via `toJson`/`fromJson`, absent → empty (existing ethos unaffected). The structural prohibition evaluator (mcp_philosophy ≥ 0.1.2) matches these; without them it falls back to its built-in heuristics. Tests: `test/ethos_fromjson_validation_test.dart`.

### Changed
- **Ethos object-graph `fromJson` now fails loud with field-named errors.** `Ethos` / `ValuePriority` / `Prohibition` / `ProhibitionException` / `JudgmentCriterion` / `DirectionalAttitude` / `EthosMetadata` / `EthosScope` previously used bare `as String` / `as List` / `DateTime.parse(... as String)` casts on required fields, so a missing field surfaced as an opaque `type 'Null' is not a subtype of type 'String'` with no hint which field. They now throw `FormatException("<owner>.fromJson: missing or invalid required <type> field '<name>'")`. This is the parse boundary for host/LLM-authored ethos (via `bk.philosophy.put`); invalid input is now diagnosable. Valid ethos round-trips unchanged. `EthosRecord.fromJson` keeps its intentional read-tolerance (stored-record recovery) — only the inner Ethos graph is strict. Additive (no API/shape change); only the error *message* on already-invalid input changes. Test: `test/ethos_fromjson_validation_test.dart`.

## [0.4.3] - 2026-06-14 - FactRecord serialization

### Added
- `FactRecord.toJson()` / `FactRecord.fromJson()` — so a `FactRecord` round-trips through persistent `KvStoragePort` adapters (the encode-fallback path domain objects rely on). `FactRecord` was the **only** fork-axis payload type lacking serialization (`SkillModule` / `ProfileDefinition` / `Philosophy` already had it); when an agent's assigned facts were persisted via fork storage they serialized to `"Instance of 'FactRecord'"` (toString) and were lost on read. Additive — no API change for existing consumers; consumers persisting `FactRecord` via generic KV should floor to this version. Test: `test/fact_record_json_test.dart`.

## [0.4.2] - 2026-06-04 - LlmRequest.effectivePrompt multi-turn fix

### Fixed
- `LlmRequest.effectivePrompt` now returns the **latest** user message
  (`lastWhere`) instead of the first (`firstWhere`) when the request
  carries a `messages` list and no explicit `prompt`. The first-user form
  was inconsistent with how callers derive history (the trailing user
  message is removed and the rest kept as history) — using the first user
  message dropped the latest turn entirely and replayed the opening
  question, breaking every multi-turn agent conversation routed through
  the LLM port adapters. Single-turn requests are unaffected
  (`first == last`).

### Backward compatibility
- Behavior change for multi-turn `messages` requests only. Any consumer
  relying on the previous first-user behavior (none known — it was a bug)
  would see the latest user turn instead. Two tests that codified the old
  behavior were corrected; a multi-turn regression test was added.
- Patch-level fix. `^0.4.0` caret consumers pick up `0.4.2` automatically;
  no downstream pubspec changes needed.

---

## [0.4.1] - 2026-05-30 - Behavior section schema (additive)

### Added
- `BehaviorSection` / `BehaviorDefinition` / `BehaviorStepDef` — new model classes under `lib/src/models/behavior_section.dart`. A behavior definition is an ordered list of declarative steps; each step carries `do` (tool/skill invocation map), `when` (guard expression), `then` (outcome routing map), `dependsOn` (step dependency list), and `onFailure` (failure jump target). The host kernel maps these to its execution engine; this section is the serializable carrier only.
- `McpBundle.behavior` — optional `BehaviorSection?` field wired through `fromJson` / `toJson` / `copyWith` / `hasContent` / `presentSections`. Emitted under the `behavior` key; omitted when null so existing bundles round-trip byte-identical.
- `behavior_section.dart` exported from the main `mcp_bundle` barrel.
- 5 new regression tests (`test/models/behavior_section_test.dart`). Total: 5065 PASS.

### Backward compatibility
- Fully additive. No existing field, section, or model changed. Bundles without a `behavior` key continue to load identically. `^0.4.0` caret consumers resolve `0.4.1` automatically.

---

## [0.4.0] - 2026-05-23 - BREAKING — `UiSection.pages` is now a Map (mcp_ui_dsl 1.3 spec alignment) + 0.3.3 staged changes folded in

### Changed (BREAKING) — `UiSection.pages` = `Map<String, PageDefinition>`
- `UiSection.pages` field type changed from **`List<PageDefinition>`** to **`Map<String, PageDefinition>`** (keyed by id). The mcp_ui_dsl 1.3 `app.schema.json` declares `pages` as `"type": "object"` (id-keyed map); the previous list form was a spec violation. Routes referencing `ui://pages/<id>` resolve against this map.
- `UiSection.fromJson` accepts both map and list inputs leniently — legacy bundles emitting the list form continue to load. List inputs synthesize the map by using `PageDefinition.id` as the key.
- `UiSection.toJson` always emits the spec-aligned map form. **JSON wire format is breaking** — a 0.3.x consumer parsing a 0.4.x emitter's output silently drops the `pages` map (the old lenient `List.cast` returns null on a Map input).
- New factory **`UiSection.fromPagesList(List<PageDefinition>)`** — call site compatibility for callers that build pages into a list variable. Synthesizes the map by `PageDefinition.id` and returns a `UiSection`.

### Migration
- Consumers using `pages.first` / `pages.map((p) => ...)` / `for (page in pages)` must update to `pages.values.first` / `pages.values.map(...)` / `for (page in pages.values)`.
- Constructor sites using `pages: <PageDefinition>[...]` (a list variable) should call `UiSection.fromPagesList(<PageDefinition>[...], ...)` instead.
- New code is recommended to use the literal map form: `pages: {'home': PageDefinition(id: 'home', ...)}`.

### Caret resolution
- A `^0.3.x` constraint does **not** resolve `0.4.0` automatically (pre-1.0 semver — caret only spans within the same minor). Consumers must update to `^0.4.0` explicitly.
- Backward read = supported (`fromJson` accepts the old list form). Forward write = incompatible (a 0.3.x consumer cannot parse the new map JSON).

### Release dependency cascade
After publishing 0.4.0, every direct consumer must update its caret and ship a patch:
- mcp_knowledge / mcp_fact_graph / mcp_skill / mcp_profile / mcp_philosophy / mcp_server / mcp_llm / mcp_client (8 packages).
- flowbrain_core.
- brain_kernel.
- flutter_mcp_ui_core / flutter_mcp_ui_runtime / flutter_mcp_ui_generator.
- appplayer_core.
- Standard / Pro / X / Custom AppPlayer derivatives.

### Internal cascade (workspace path overrides applied; all tests passing)
- `lib/src/io/mcp_bundle_loader.dart` — `for (var page in ui.pages)` → `pages.values`.
- `lib/src/validator/mcp_bundle_validator.dart` — `_validateUiSection` iterates `entries` with error locations rendered as `ui.pages[<key>]`. `_validateReferences` and `_validateIntegrity` cross-section checks use `pages.values`.
- All 5062 tests pass.

### Note on the 0.3.3 staged changes
The 0.3.3 changes listed below were staged but never published. They are folded into this 0.4.0 release: the additive 5 sections, BundleFolder additions, loader Section forward fix, schemaVersion additions, authoring layer, round-trip gaps, and chrome user-zone fields all ship together with the BREAKING `UiSection.pages` change in this single release.

---

## [0.3.3] - 2026-05-13 - Knowledge Section data extension + Authoring layer boost + Round-trip gap fix + Chrome user-zone fields



### Added — WiringSection chrome user-zone (2026-05-20, additive)
- `WiringSection.titlebar` + `WiringSection.statusbar` — two optional single-string payloads rendered in the host chrome's titlebar / statusbar user-zones. `{{key}}` tokens resolve against the active tab's runtime state by host policy; single-payload semantics keeps the host out of the bundle's intra-zone layout. fromJson / toJson / copyWith all wired; omitted when null so existing bundles round-trip byte-identical. Spec §06.4a defines the host behavior. Closes the wiring round-trip drop that forced `vibe_studio_base/_readRawWiring` to bypass the typed model. Regression: 2 cases in `test/models/round_trip_gaps_test.dart` (round-trip preserve + omit-when-null). Tracks `cherry/tracks/mcp-bundle-authoring-d1-d2-d3-2026-05-19.md` (continued, 2026-05-20).

### Added — Round-trip gaps (2026-05-19, additive · G1/G2/G3/G5)
- **G1**: 3 new top-level sections modeled — `chat` (`ChatSection` · `slashCommands[]` + `agent` · accepts both inline `tool`+`args` and nested `directDispatch.{tool,args}`), `wiring` (`WiringSection` · `domainActions[]` button|selectGroup discriminator + `lifecycle[]` + `settings[]` + `lifecycleStateBindings`), `settings` (`SettingsSection` · `sections[]` × `fields[]` × free-form `extra` pass-through). Top-level canonical position per spec §06 update; loader accepts legacy `manifest.<key>` nested position as alias (top-level wins on collision). `McpBundle.{chat, wiring, settingsSection}` final fields + fromJson/toJson/copyWith all wired; `_resolveSection` helper handles dual location. Closes round-trip silent loss of 3 sections digest observed by Diora during D1/D2/D3 adoption.
- **G2**: `McpBundle.fromJson` + `McpBundleLoader.fromJson` now absorb every top-level key the model does not recognise into `extensions._unmodeledTopLevel` and re-spread them via `McpBundle.toJson`. Forward-compat — bundles authored against a future spec extension round-trip through today's loader without silent loss. Author-supplied `extensions` channel preserved unchanged.
- **G3**: `RequiresSection` preserves the empty-array `builtinAtoms` / `builtinTools` shape when the author declared the field explicitly. Distinguishes "author wrote `[]` — bundle is fully portable" from "field absent". `_hadExplicitAtoms` / `_hadExplicitTools` flags drive emit; existing `isEmpty` / `copyWith` semantics unchanged.
- **G5**: `McpBundleMutator.mutate` accepts `McpLoaderOptions? options` and forwards to `loadDirectory` — callers can mutate legacy bundles (missing top-level `schemaVersion`, etc.) by passing `const McpLoaderOptions.lenient()`. Default remains strict.
- G4 (mid-section schemaVersion noise) reverted — spec §3.2 mandates `schemaVersion` always emit; the noise was a spec-driven choice, not a defect. Decision recorded in cherry track.
- Regression: 10 new cases in `test/models/round_trip_gaps_test.dart` covering all 4 gaps × forward / legacy / collision paths. Tracks `cherry/tracks/mcp-bundle-authoring-d1-d2-d3-2026-05-19.md` (continued).

### Added — Authoring layer (2026-05-19, additive)
- `McpBundleWriter.writeManifest(bundle, mbdPath, {indent})` — writes `manifest.json` **only**, leaving every reserved-folder file (`knowledge/`, `agents/`, …) untouched. Use for partial mutations that don't change disk-side resource files. Fraction of the I/O cost of a full `writeDirectory`, races less with concurrent readers. Caller carries the consistency contract (manifest ↔ reserved-folder coherence) — `writeDirectory` is still canonical when both sides change. The existing `writeDirectory` now delegates its manifest write through the same internal helper for DRY.
- `McpBundleMutator.mutate<R>(mbdPath, {fn, timeout, useFileLock, indent})` — transactional load → mutate → write. Three layered guards: (1) per-`mbdPath` in-process FIFO mutex; (2) opt-in OS-level advisory file lock on a `.mbd-lock` sentinel for cross-process safety; (3) optimistic sha256 checksum of `manifest.json` captured at load and verified just before write. Mutation closure returns `MutationOutcome(updated, result)` — null `updated` skips the write entirely; thrown errors abort with no disk side-effect. New `BundleMutationException` reports `BundleMutationReason.timeout` / `lockFailed` / `conflict` so callers can distinguish race vs application errors. Solves the last-write-wins window when multiple authoring surfaces (UI editor + chat agent + headless mcp-server LLM) mutate the same bundle.
- `PartialValidators` facade — pre-insertion validation for 10 entry types: `validateKnowledgeSource` / `validateKnowledgeDocument` / `validateAgent` / `validateFact` / `validateSkill` / `validateProfile` / `validatePhilosophy` / `validateWorkflow` / `validatePipeline` / `validateRunbook`. Each returns `null` for valid entries or a `List<String>` of issues. Combines explicit required-field check (closes the silent fallback gap where `fromJson` coerces missing `id` to empty string) with a smoke `XxxEntry.fromJson(entry)` parse to catch hard shape errors. Lets host authoring tools reject invalid entries before they reach disk — replaces ad-hoc per-mutator `id != null` checks that previously had to track the model's `required` ctor fields by hand. Whole-bundle `McpBundleValidator` still runs at load time for cross-reference integrity (not replaced). Regression: 9 new cases in `test/validator/partial_validators_test.dart`, 9 transaction + 2 writeManifest cases in `test/io/bundle_mutator_test.dart`. Tracks `cherry/tracks/mcp-bundle-authoring-d1-d2-d3-2026-05-19.md`.

### Added
- `schemaVersion` field added to `AgentsSection` / `FactGraphSection` / `PhilosophySection` / `PolicySection` / `ProfilesSection` / `RequiresSection` (default `'1.0.0'`, additive — backward compatible). Aligns the 6 sections that previously lacked the slot with the common section pattern (spec 1.0 §3.2: every typed section MUST expose `schemaVersion` defaulting to `'1.0.0'`). `fromJson` falls back to `'1.0.0'` when the key is absent, so bundles authored before this release continue to load identically. `toJson` always emits `schemaVersion`. `FactGraphSection`'s legacy `version` field is preserved alongside the new `schemaVersion` — both round-trip independently. New regression cases per section in `test/models/{agent,philosophy,policy,profile,fact_graph,requires}_section_test.dart` cover default + parse + round-trip + copyWith.
- `FactsSection` + `Fact` class (subject/predicate/object/confidence?/source?/metadata) — inline path under `manifest.facts[]`.
- `WorkflowsSection` + `WorkflowEntry` (id/name/version/description?/steps/metadata) — `manifest.workflows[]`.
- `PipelinesSection` + `PipelineEntry` (stages) — `manifest.pipelines[]`.
- `RunbooksSection` + `RunbookEntry` (procedure) — `manifest.runbooks[]`.
- `ToolsSection` + `ToolEntry` + `ToolKind` enum (host/mcp/cloud/js) — inline path under `manifest.tools[]`. Standard surface where Studio and AppPlayer receive a bundle's tool declarations. The `target` map is kind-discriminated (host=`{}` · mcp=`{transport,url?,command?,args?}` · cloud=`{url}` · js=`{entry,fn}`). Validator is lenient — only checks that `name` is present, `kind` is not `unknown`, and `name` values are unique.
- `ToolEntry.outputSchema` field (additive · `Map<String, dynamic>?` · no enforced JSON Schema dialect) — mirrors `inputSchema`. Defaults to `null`; `fromJson` / `toJson` / `copyWith` all preserve it. When the host advertises a response shape, callers can use it to validate the `mergeState` auto-merge contract (mcp_ui_dsl 1.3 §3.10). Closes the gap where on-disk `.mbd/manifest.json` `tools.tools[]` entries were already emitting `outputSchema` but only the raw map was accessible — there was no typed getter. Validator policy stays lenient (`outputSchema` shape is not enforced). Test cases live in `test/models/tools_test.dart` (map round-trip · null default · copyWith · independence from `inputSchema`).
- `McpBundle` gains 5 new top-level fields — same pattern as the existing `skills` / `profiles` / `philosophy` / `agents`.
- **5 new BundleFolder entries: `facts` · `workflows` · `pipelines` · `runbooks` · `tools` (additive · existing 7 unchanged).** `BundleFolder.values` grows 7 → 12 (declaration order: ui · assets · skills · knowledge · facts · workflows · pipelines · runbooks · tools · profiles · philosophy · agents). Companion surface for callers that want to carry large facts / workflow / pipeline / runbook / tool definitions in a dedicated reserved subfolder instead of inline inside the manifest.
- `McpBundle` gains 5 new typed accessors — `factsResources` · `workflowsResources` · `pipelinesResources` · `runbooksResources` · `toolsResources` (each wrapping `bundle.resources(BundleFolder.X)`). Same pattern as the existing `uiResources` / `assetResources` / `skillResources` / `knowledgeResources` / `profileResources` / `philosophyResources` / `agentResources`.

### Fixed
- **Loader `fromJson` missing Section forward** — `McpBundleLoader.fromJson` (the canonical entry point used by `loadFile` / `loadDirectory` / `fromJsonString`) only forwarded 4 sections (`ui` · `skills` · `assets` + `extensions`) when assembling the returned `McpBundle`. Every other typed top-level Section the model declares — `knowledge` · `flow` · `profiles` · `philosophy` · `agents` · `facts` · `workflows` · `pipelines` · `runbooks` · `tools` · `requires` · `factGraphSchema` · `factGraphSection` · `bindings` · `tests` · `policies` · `integrity` · `compatibility` — was silently dropped at the loader boundary even when present in the source JSON. Hosts using `McpBundle.fromJson` directly observed the right shape; hosts going through the loader did not. The internal `_ParsedSections` container and `_parseSections` phase had no awareness of the missing 18 sections at all. This release expands `_ParsedSections` to hold every typed top-level field the model carries, parses each section in `_parseSections` via a generic `_parseSection<T>` helper that mirrors the canonical `models/bundle.dart` `McpBundle.fromJson` per-section pattern (presence check → typed `fromJson` → on-failure record error + skip warning + null), and forwards every parsed section into the assembled `McpBundle(...)` constructor call. `_resolveAssetPaths` (the post-`loadDirectory` step that rewrites relative `contentRef` paths to absolute) similarly hand-rolled a constructor call that dropped most sections; it now uses `bundle.copyWith(assets: …)` so every other section the loader assembled survives path resolution. Strictly additive — no existing field shape changed, no existing forward removed, schemaVersion stays `'1.0.0'`, pubspec stays `0.3.3`. Bundles using only the historical 4 sections continue to load identically (verified by backward-compat regression tests).

### Backward compatibility
- Fully additive. Existing fields, sections, and the 7 original BundleFolder entries are unchanged (no renames, no aliases). `KnowledgeSection` / `BundleFolder.knowledge` / `bundle.knowledgeResources` are untouched. schemaVersion stays `'1.0.0'`.
- Existing `.mbd` bundles authored against 0.3.2 keep working — a `^0.3.0` caret still resolves. The 5 new folders only appear on disk when the host writes them explicitly.
- The inline data path for the 5 new sections is unchanged (the `facts` / `workflows` / `pipelines` / `runbooks` / `tools` keys inside `manifest.json`). The new folder surface is the companion location.
- Loader Section forward fix: bundles that depend only on `ui` / `skills` / `assets` / `manifest` / `extensions` continue to load unchanged. Sections previously dropped by the loader become visible automatically — host code that already null-checks every section field is unaffected; host code that asserts a previously-dropped section is null will need to update.

---

## [0.3.2] - 2026-05-07 - `factGraphSection` wired into `McpBundle`

### Added
- `McpBundle.factGraphSection` — `FactGraphSection?` field exposing FactGraph instance data (entities / facts / relations / summaries / policies, embedded inline or referenced externally per `FactGraphSection.mode`). The `FactGraphSection` model existed since 0.3.0 but was not wired through `McpBundle`'s constructor / `fromJson` / `toJson` / `copyWith` / `hasContent` / `presentSections`, so adapters that wanted to round-trip fact instances inside a bundle had no canonical slot. This release adds the wire so consumers can persist fact instance data alongside the existing `factGraphSchema` (type definitions). Strictly additive — no existing field shape changed; bundles produced by 0.3.x clients continue to load unchanged.

---

## [0.3.1] - 2026-05-04 - EthosRecord JSON round-trip + `agents` reserved folder

### Added
- `EthosRecord.fromJson` / `EthosRecord.toJson` — adapters that persist ethos records via `dart:convert` (KV stores, file-backed adapters, network bridges) can now serialize without ad-hoc per-host glue. `payload` is preserved as-is, `createdAt` round-trips through ISO-8601, `active` defaults to false when absent.
- `BundleFolder.agents` — seventh reserved bundle folder for agent definitions (4-axis bindings + runtime config). Companion `Bundle.agentResources` getter exposes the same `BundleResources` surface as the other six folders. Hosts that bundle agents alongside ui / skills / knowledge / profiles / philosophy now have a canonical on-disk slot.
- `AgentsSection` / `AgentDefinition` — typed model for agent definitions inside a bundle (the static description that a host runtime instantiates into a live agent: role, four-axis bindings — profiles / skills / facts / philosophies — and runtime config such as model / tools / behavior).
- `PhilosophySection` — typed model for philosophy / ethos definitions (guiding principles paired with applied examples and counter-examples). Distinct from `PolicySection` — philosophy captures *why* and *what to learn from*, policy captures *what to enforce*.
- `EthosStorePort` extensions — additional accessor methods so consumers (e.g. `mcp_knowledge.PhilosophyFacade.getEthosById`) can resolve ethos records by id without scanning, completing the symmetry with the other knowledge stores.

---

## [0.3.0] - 2026-04-28 - Standard Port Catalog & Install Pipeline

### Added
- **Standard Port Catalog (40+ ports)** — capability-named contracts spanning UI/Form, IO devices, Knowledge (facts, entities, claims, evidence, candidates, summaries, patterns, index, retrieval), Profile (appraisal, decision, expression, summaries), Skill (registry, runtime), Ops (workflow, pipeline, runbook, runs, schedule trigger), Philosophy (ethos store, philosophy), Analysis (function, datasource), and shared services (mcp, metrics, notification, audit, approval, asset, flow, ingest).
- **Bundle install / sign / pack subsystem** (`lib/src/install/`) — BundleSigner, BundlePacker, BundleInstaller, InstallPolicy, TrustStore, RuntimeDescriptor.
- **Bundle storage subsystem** (`lib/src/io/`) — BundleStoragePort with File / HTTP / Memory adapters, BundleRepository, BundleResources, type coercion utilities.
- Profile and Skill model packages, fact-graph schema/section, integrity, and policy models.

### Changed
- Expression engine split into lexer / parser / AST / evaluator / functions modules.
- Manifest and UI section: `ui/` reserved folder is now canonical; UiSection typed fields deprecated (round-trip only, removal targeted for 0.6.0).
- LLM port refined.

### Removed
- `lib/src/loader/` legacy loader — replaced by `lib/src/io/` storage subsystem.

---

## [0.2.1] - Channel Port & Port Contracts

### Added

#### Channel Port (`package:mcp_bundle/ports.dart`)

Universal bidirectional communication interface for the MCP ecosystem.

- **ChannelIdentity**
  - Platform identifier (slack, telegram, discord, http, websocket, etc.)
  - Channel-specific ID (workspace ID, server ID)
  - Optional display name
  - JSON serialization support

- **ConversationKey**
  - Unique conversation identifier
  - Combines channel identity with conversation ID
  - Optional user identifier
  - Equality and hashing support

- **ChannelAttachment**
  - File/media attachment model
  - Type, URL, filename, MIME type, size
  - JSON serialization support

- **ChannelEvent**
  - Incoming event from channels
  - Unique event ID for idempotency
  - Conversation key, type, text content
  - User ID/name, timestamp
  - Attachments and platform metadata
  - Factory: `ChannelEvent.message()` for message events

- **ChannelResponse**
  - Outgoing response to channels
  - Text and rich block content
  - Attachments and reply-to support
  - Platform-specific options
  - Factories: `ChannelResponse.text()`, `ChannelResponse.rich()`

- **ChannelCapabilities**
  - Feature flags for channel implementations
  - text, richMessages, attachments, reactions
  - threads, editing, deleting, typingIndicator
  - Maximum message length constraint
  - Presets: `ChannelCapabilities.full()`, `ChannelCapabilities.textOnly()`

- **ChannelPort (Abstract)**
  - Universal interface for channel communication
  - `identity`, `capabilities`, `events` stream
  - `start()`, `stop()`, `send()` methods
  - Optional: `sendTyping()`, `edit()`, `delete()`, `react()`

- **Stub Implementations**
  - `StubChannelPort` for testing with event simulation
  - `EchoChannelPort` for echo-back testing

---

## [0.1.0] - Initial Release

### Added

#### Core Features
- **Bundle Schema**
  - `McpBundle` model as the main container
  - `BundleSkill` for skill definitions
  - `BundleProfile` for profile definitions
  - `BundleKnowledge` for knowledge items
  - Metadata and versioning support

- **Bundle Loader**
  - `BundleLoader` for loading and saving bundles
  - File-based loading with `.mcpb` format
  - URL-based loading for remote bundles
  - JSON data loading for in-memory bundles
  - Bundle serialization and deserialization

- **Bundle Validator**
  - `BundleValidator` for comprehensive validation
  - Schema validation for all bundle components
  - Reference integrity checking
  - Warning and error reporting
  - Customizable validation rules

- **Expression Language**
  - `ExpressionEvaluator` for template processing
  - Mustache-style variable syntax `{{variable}}`
  - Conditional sections `{{#condition}}...{{/condition}}`
  - Inverted sections `{{^condition}}...{{/condition}}`
  - Array iteration `{{#array}}...{{/array}}`
  - Nested property access `{{user.address.city}}`
  - Built-in functions for data manipulation

- **Validation Results**
  - `BundleValidation` with errors and warnings
  - Detailed error messages with locations
  - Validation context for debugging

### Data Models
- `McpBundle` - Main bundle container
- `BundleSkill` - Skill definition in bundle
- `BundleProfile` - Profile definition in bundle
- `BundleKnowledge` - Knowledge item in bundle
- `BundleValidation` - Validation result

### Expression Features
- Variable interpolation
- Conditional rendering
- Array iteration
- Nested property access
- Function calls

