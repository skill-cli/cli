# Changelog

User-visible changes are recorded here in Keep a Changelog style. Follow the
family [versioning policy](https://github.com/kagome-sh/.github/blob/master/VERSIONING.md)
and the [release checklist](Documentation/Reference/Release.md).
Earlier history is in [GitHub releases](https://github.com/skill-cli/cli/releases).

## Unreleased

- `skill` shares `facet.yaml` and `facet.lock` with Facet. See the
  [state reference](Documentation/Reference/CLI.md#doctor-and-state) for the
  project and user locations.
- Removed `skill watch`. Use `skill update` to preview changes to installed skills.

## 0.5.1

### Changed

- Upgraded agents-tools/agents-core from 0.3.1 to 0.3.8 for skill and watch
  operations. User-scope skills now install in each agent’s own directory.
  Review existing entries in `~/.agents/skills` when upgrading. Agents can
  still discover skills there even if only one agent should use them.

## [0.5.0]

### Changed

- Skill commands use the project or user `agents.yaml` declaration and the
  version 2 JSON ledger shared with `agents`. Prepare the declaration for an
  existing scope before updating its skills.
- Editing skill selections preserves other declared components and their
  configuration. Skill previews and watch status can be read without applying
  pending changes.

## [0.4.0] - 2026-10-28

Built on agents-tools/core 0.2.0.

### Changed

- `agents.json` and `agents.resolved` are written in Prettier's default JSON
  layout, as agents 0.2.0 writes them. A command that writes state rewrites a
  file in the earlier layout even when its content is unchanged.
- `watch` reports instructions files in subdirectories of `instructions/` and
  `.agents/instructions/`, named by their path inside the container, such as
  `epd/review`; `watch diff` accepts that name.
- **Breaking**: `watch` no longer reports `AGENTS.md` and `GEMINI.md` in
  `instructions/` and `.agents/instructions/`, in its text or JSON output.

### Fixed

- Commands no longer stop with `invalid section reference` in a project whose
  declaration selects the project's own instructions files by bare name, as
  agents 0.2.0 writes it; such a declaration may also omit `sources`.
- Sources whose committed tree has a dangling symbolic link that stays inside
  it, such as one to an uncommitted file, are installed instead of rejected.

## [0.3.2] - 2026-10-25

Built on agents-tools/core 0.1.2.

### Added

- Update previews and completion lines show resolved versions alongside revisions.
- Update previews show executable-mode changes and each agent's added, removed,
  unchanged, or changed-mode membership, including live edit installations with
  no file differences. Missing locks are identified as unrecorded membership.
- Version 1 update JSON adds resolved versions, executable flags, missing-lock
  status, and per-agent before/after membership.

### Changed

- **Breaking**: Requires macOS 15 or later; source builds require Swift 6.3 or
  later. Upgrade macOS before installing and use a compatible Swift toolchain
  when building from source.

### Fixed

- Executable-only updates are displayed and applied even when content hashes or
  revisions are unchanged.
- Update file grouping and recipient completions use the prepared membership
  report, including new recipients and recipients sharing a physical path.

## [0.3.1] - 2026-10-20

Built on agents-tools/core 0.1.1.

### Fixed

- Sources accept typed selectors again, as in
  `skill add larksuite/cli@from:1.0.0@skill:lark-base`: `@branch:`, `@ref:`,
  `@revision:`, `@exact:`, `@from:`, `@minor:`, `@path:`, and `@skill:`.
- Adding a source whose last path component another source already uses, such
  as a second `…/skills` repository, declares it under a prefixed alias like
  `anthropics-skills` instead of failing.

## [0.3.0] - 2026-10-19

### Added

- Watch subscriptions with status, file diffs, and explicit acknowledgement
  through `skill watch add`, `watch diff`, and `watch seen`.
- Unified file diffs for update previews, with readable summaries and paths.

### Changed

- Rebuilt the CLI on shared agents core with `agents.json` declarations and
  `agents.resolved` locks in project `.agent/` or user `~/.agents/`. Skill names
  are positional arguments; updates preview changes before `--apply` writes.
  Existing 0.2 state is not read, and 0.2 installations are never replaced:
  move or remove them, then add sources and watch subscriptions again.
  See [upgrading from 0.2](Documentation/Migrations/From0.2.md).

### Removed

- The 0.2 watch ledger and `review` commands; watch now uses subscriptions.

### Fixed

- Git failures now include concise diagnostics and recovery guidance.
- Adding or installing a skill never replaces a directory, file, or link that
  the scope's lock does not manage, such as a hand-written skill.

[0.4.0]: https://github.com/skill-cli/cli/compare/v0.3.2...v0.4.0
[0.3.2]: https://github.com/skill-cli/cli/compare/v0.3.1...v0.3.2
[0.3.1]: https://github.com/skill-cli/cli/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/skill-cli/cli/compare/v0.2.2...v0.3.0
