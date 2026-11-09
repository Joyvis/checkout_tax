# Contributing

One workflow for every change, whether a person or an AI agent writes the code. Agents also
follow [AGENTS.md](AGENTS.md).

## Environment

Use the dev container (DevPod: `devpod up .`; VS Code: "Reopen in Container"). It runs
`bin/setup`, which installs gems and runs the specs and lint once. Outside a container, install
the Ruby version in `.ruby-version` and run `bin/setup`.

`bundle exec rake` runs specs and lint. It must pass before every commit.

## Workflow

1. **Discuss.** State the problem, not the solution. List the open questions and answer them
   before writing code.
2. **Record the decision.** If the change introduces or alters a decision — behaviour, contract,
   dependency, limit — write an ADR from [`docs/adr/0000-template.md`](docs/adr/0000-template.md)
   with status `Proposed`. Small fixes that don't change a decision skip this step.
3. **Approve.** A maintainer changes the status to `Accepted`.
4. **Implement test-first.** Write the failing spec, then the code. Keep commits small; each one
   carries its spec and leaves `bundle exec rake` green. Update affected ADRs and the README in
   the same commit.
5. **Review.** Open a pull request and fill in its checklist.
6. **Release.** Add the change to `CHANGELOG.md`, bump the version following
   [ADR 0007](docs/adr/0007-input-contract-and-validation.md#versioning), and tag it.

## ADR lifecycle

`Proposed` → `Accepted` → `Superseded by NNNN` (whole or in part).

ADRs are never deleted or rewritten after acceptance. When a decision changes, a new ADR
explains what changed and why, and the old one gets a status line pointing to it.

## Example: configurable rule sets

[ADR 0004](docs/adr/0004-tax-rules-as-composable-objects.md) lists configurable rule sets as
"considered, not built". Suppose a second jurisdiction now needs rates defined as data.

1. Discuss what the new jurisdiction requires and why constructor arguments and custom rule
   classes no longer suffice.
2. Write `docs/adr/0011-configurable-rule-sets.md` (`Proposed`), referencing ADR 0004 and
   ADR 0003 (the tax class vocabulary would have to become configurable too).
3. Once accepted, set ADR 0004's status to `Accepted; superseded in part by 0011`.
4. Implement test-first. The payload or API changes, so this is a breaking change: while the
   gem is in `0.x`, bump the minor version and describe the break in the CHANGELOG.
5. Update the assumptions table in the README.

## Commits

[Conventional Commits](https://www.conventionalcommits.org/): `feat:`, `fix:`, `test:`,
`docs:`, `refactor:`, `chore:`, `ci:`. Subject in the imperative, body explaining why.
