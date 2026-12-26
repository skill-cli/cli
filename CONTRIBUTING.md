# Contributing

This SwiftPM package owns the `skill` command layer. Keep changes small and
aligned with [package ownership](Documentation/Architecture/Package.md).
Follow the family [change flow](https://github.com/kagome-sh/.github/blob/master/MAINTENANCE.md#change-flow)
for commits, review, and delivery.

## Development Loop

Requires Swift 6.3 or later on macOS 15 or later, or Linux.

```sh
swift build
(
  test_home=$(mktemp -d) &&
    trap 'rm -rf "$test_home"' EXIT &&
    env -i PATH="$PATH" HOME="$test_home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null swift test
)
swift build -c release
swift format lint --strict --configuration .swift-format --recursive Package.swift Sources Tests
```

Strict formatting must produce zero findings. Executable tests create local
Git sources and isolated homes; subprocesses use an explicit environment and
fixtures clean up on exit. Help, version, and usage-error assertions live in
`Tests/CLITests/ExecutableTests.swift`. For workflow changes, run `actionlint`.
When changing presentation assets, follow the
[local rendering checks](Documentation/Reference/ReadmeDemo.md#local-rendering).

## CI

The family [maintenance declaration](https://github.com/kagome-sh/.github/blob/master/MAINTENANCE.md#activation-and-required-checks)
owns the required contexts and their activation. The callers in
`.github/workflows/` pin the shared workflows to a reviewed full commit SHA.

Required checks are exactly `policy / policy` and `validate / result`.

| Context | Validation |
| --- | --- |
| `policy / policy` | Commit identity and signatures, Conventional Commit subjects, PR titles, and added-line policy |
| `validate / result` | Aggregate of strict formatting, tests, release build, and terminal demo recording checks using `.github/swift-package.json` |

The shared workflows live in
[kagome-sh/github-workflows](https://github.com/kagome-sh/github-workflows).
The macOS compiler entry uses Xcode 26.6 on macOS 26. Linux validation uses
the digest-pinned Swift image in `.github/swift-package.json`. Formatting covers
`Package.swift`, `Sources`, and `Tests` with `.swift-format`.
The demo job builds `skill`, re-records `.github/assets/terminal/script.yml`,
and uploads the regenerated `recording.json` on drift for review and commit.

Render and check the terminal SVGs and social preview locally with the
organization presentation toolchain against
[skill-cli/.github's DESIGN](https://github.com/skill-cli/.github/blob/master/DESIGN.md),
fonts, and catalog. Follow [presentation reproduction](Documentation/Reference/ReadmeDemo.md)
for the toolchain reference and asset locations.

Policy and CI run on branch pushes and on opened, synchronized, or reopened
pull requests. Title edits rerun only policy. Both callers support manual
dispatch; manual policy runs validate the selected head commit. These are
development checks; follow the release checklist for release validation.
Weekly Dependabot PRs cover Swift packages and GitHub Actions.

### Shared command parity

Build both CLIs against the same core revision and pass the Facet executable
to the manual check.

```sh
python3 scripts/check-parity.py --facet /path/to/facet
```

The runner compares skill lifecycle state bytes, JSON reports, human output,
and diagnostics across project and user scope. It also checks that alternating
between clients preserves instruction state. Fixtures use isolated environments
under `.build/` and are removed after the run.

## Change Guidelines

- Keep parsing, terminal output, recovery presentation, and exit codes in
  `Sources/CLI`; test them in `Tests/CLITests`.
- Port shared command changes from kagome-sh/facet, keeping the layout parallel.
- Change reusable behavior and its tests in kagome-sh/kagome-core. The command target
  calls `SkillOperations` and uses `KagomeManifest` value types to display
  diagnostics; declaration fixtures pass `KagomeCore` domain values through
  the manifest document editor.
- Preserve other components' declarations, locked records, and targets.
- Update the CLI reference, schemas, companion skill, and architecture when
  their contracts change. Keep historical records in their owning directories.

For local integration, build with the sibling `../kagome-core` checkout. Follow
[Releasing skill](Documentation/Reference/Release.md) to switch to a published
core dependency and validate a release.

## Pull Requests

Describe the resulting behavior, validation results, and documentation changes.
