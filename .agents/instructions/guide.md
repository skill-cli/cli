---
description: Keep skill-cli a thin command layer that shares Facet state and preserves other components.
---
# skill-cli Agent Guide

## Command Layer

- This package is a command layer. Keep CLI parsing and terminal behavior in
  `Sources/CLI`; reusable behavior belongs to `KagomeCore` and `KagomeSkills`
  in kagome-sh/kagome-core.
- Mirror the Facet CLI file layout and shared skill command behavior.
- Call only `SkillOperations`; preserve other component declarations, locked
  records, and target files.
- Keep CLI tests in `Tests/CLITests` with explicit subprocess environments.
- Keep package-domain prefixes out of internal target names unless the package
  boundary stops making that context clear.
- `scripts/check-parity.py` is a manual check.
