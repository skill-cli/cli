# Package Architecture

`skill-cli` builds the `skill` executable, a skills command layer over
[kagome-sh/kagome-core](https://github.com/kagome-sh/kagome-core). Source builds support
macOS and Linux. `Package.swift` owns the Swift language/toolchain and macOS
deployment minimums; `.github/swift-package.json` pins the CI toolchains.

## Products and Ownership

```text
skill (executable product)
  CLI ──> ArgumentParser
      ├─> KagomeCore
      ├─> KagomeManifest (diagnostic value types)
      ├─> KagomePaths (deployment path rendering)
      ├─> KagomeSkills ──> KagomeCore
      └─> KagomeUpdates (SkillOperations lifecycle extensions)
  CLITests ──> CLI
           ├─> KagomeCore
           ├─> KagomeManifest
           ├─> KagomeInstructions (fixture setup)
           └─> KagomeUpdates (fixture setup)
```

`Package.swift` owns the graph and uses a sibling core checkout for local
integration. `Package.resolved` records the exact remote dependency versions.

The CLI owns argument validation, help, version output, JSON report schemas,
terminal rendering, recovery notices, and exit codes. It displays located
`ManifestFailure` diagnostics using `KagomeManifest` value types and calls `SkillOperations`
for discovery, add, list, update, restore, removal, initialization, and doctor.
`KagomeSkills` owns skill discovery, inspection, snapshots, and initialization. `KagomeUpdates`
provides the public `SkillOperations` extensions for add, remove, restore, and
update, coordinating declaration edits and installation transactions through core.
`KagomeManifest` owns static declaration parsing and byte-preserving edits of
`facet.yaml`. Tests use the document
editor with `KagomeCore` domain payloads to prepare declaration fixtures.
`KagomeCore` owns source identity,
requirements, cache, declaration, resolved state, transactions, recovery, and
agent locations. Instruction declarations, locked records, and target files
remain owned by instruction operations and are preserved by skill operations.

## Source Inventory

The layout parallels `kagome-sh/facet` so shared command changes can be ported
mechanically. `skill` flattens the `facet skill` group and uses its optional
named update command for both selected and all-skill updates.

| File | Responsibility |
| --- | --- |
| `Sources/CLI/EntryPoint.swift` | Root command, BuildInfo, parsing, help dispatch, exit status |
| `Sources/CLI/Options.swift` | Scope, agent, discovery, mode, and requirement options |
| `Sources/CLI/SkillCommands.swift` | Add, list, remove, and init commands |
| `Sources/CLI/LifecycleCommands.swift` | Install, update options and command, doctor roots |
| `Sources/CLI/Terminal.swift` | One recovery retry, errors, skill summaries, completions, JSON encoding |
| `Sources/CLI/HumanOutput.swift` | Display paths, item markers and ordering, typed file differences |
| `Sources/CLI/LineDiff.swift` | Unified line diffs, context hunks, empty-file and binary notices |
| `Sources/CLI/SkillRendering.swift` | Skill-relative file grouping, deployment-link filtering, recipient completions and inventory |
| `Sources/CLI/JSONReports.swift` | Versioned CLI report DTOs |
| `Tests/CLITests/CLIFixture.swift` | Isolated homes, local Git sources, subprocess runner, cleanup |
| `Tests/CLITests/ParsingTests.swift` | Option mapping and invalid combinations |
| `Tests/CLITests/HumanOutputTests.swift` | Unified diffs, paths, ordering, controls, and multiline diagnostics |
| `Tests/CLITests/HumanExecutableTests.swift` | Readable output, repins, completions, and Git diagnostics |
| `Tests/CLITests/SkillRenderingTests.swift` | Physical deployment-link paths through symlinked homes |
| `Tests/CLITests/UpdateReportingTests.swift` | Versions, executable flags, membership, and missing-lock output |
| `Tests/CLITests/SkillOutputExecutableTests.swift` | Shared and divergent diffs, modes, recipients, and recovery |
| `Tests/CLITests/ConventionTests.swift` | Recovery, fixture cleanup, file snapshot encoding, terminal sanitization |
| `Tests/CLITests/ExecutableTests.swift` | Lifecycle, help, output schemas, exits, environment isolation |
| `Tests/CLITests/ManifestBoundaryTests.swift` | Declaration no-ops, comments, missing declaration, and read-only pending recovery |
| `Tests/CLITests/StateBoundaryTests.swift` | Instruction preservation and state ownership through the executable |

## Data Flow and State

Commands parse options, call `SkillOperations`, then render its returned models.
Updates provide a callback that renders unified file diffs before core commits
replacements. Human output groups identical skill changes across recipients and
omits deployment-link moves. Core's membership rows supply recipients and physical
installation roots for update previews and completion; no separate inventory
read is needed. JSON retains exact snapshots and absolute paths.
`install` uses exact locked pins and recipients.

Both CLIs use the root `facet.yaml` declaration and the tool-owned JSON
`facet.lock`. The project runtime state lives under `.agents/.facet/`.
User scope splits configuration, data, runtime state, and acquisition caches
across `~/.config/kagome/`, `~/.local/share/kagome/`, `~/.local/state/kagome/`,
and `~/.cache/kagome/`, respectively. Installed links target durable deployment
snapshots in `.agents/.facet/deployed/` or `~/.local/share/kagome/deployed/`.
The acquisition caches in `.agents/.facet/cache/` and `~/.cache/kagome/` are
disposable. Skill operations preserve the optional `facet.local.yaml` overlay
and other components' declarations, records, and targets.
Core owns validation, deterministic encoding, source mirrors, pinned content,
installation paths, locking, transaction journals, and pruning. Read commands
may populate caches, while doctor only inspects existing state. Mutating
commands recover a consistent generation and retry once with a stderr notice.
Doctor reports pending recovery as an error without changing state. See core's
[state architecture](https://github.com/kagome-sh/kagome-core/blob/master/Documentation/Architecture/State.md)
for those invariants and [CLI reference](../Reference/CLI.md) for the command contract.

## Validation and Supporting Artifacts

CLI tests exercise the executable with explicit environments and local Git
fixtures, cleaning up their own roots. Core's tests own resolver, discovery,
artifact, storage, concurrency, and installation algorithm coverage.
`scripts/check-parity.py` manually compares skill lifecycle behavior with
a supplied Facet executable, including exact declaration and lock bytes,
JSON reports, and normalized terminal output.
CI requires `policy / policy` and `validate / result`. Package validation covers
strict formatting, tests, a release build, and terminal demo recording checks.
Executable tests own help, version, and usage-error assertions.

`Documentation/Reference/Schemas/` owns JSON schemas. `skills/skill-cli/` is the
bundled companion skill, separate from SwiftPM targets. Formulae and packaging
publication belong to the [Homebrew tap](https://github.com/skill-cli/homebrew-tap).
Decision, migration, and archive documents retain their historical scope.
