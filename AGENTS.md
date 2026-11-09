# AGENTS.md

Rules for AI coding agents working in this repository. Humans follow the same rules; the full
change workflow lives in [CONTRIBUTING.md](CONTRIBUTING.md).

## Context

`checkout_tax` is a dependency-free Ruby gem. A host application calls it at checkout with the
cart's line items; it applies basic sales tax and import duty and returns a receipt.

Sources of truth, in this order:

1. Architecture decision records in [`docs/adr/`](docs/adr/).
2. [README.md](README.md).
3. The specs.

**Before changing behaviour, read the ADRs. If a request contradicts an accepted ADR, stop and
propose a new ADR — never silently change a decided behaviour.**

## Architecture rules

- Three layers, dependencies pointing inward:
  - **Domain** (`Money`, `LineItem`, `Basket`, `Receipt`, tax rules, `TaxPolicy`,
    `ReceiptBuilder`): pure Ruby. No JSON, ENV, logging, I/O or framework knowledge.
  - **Application** (`Calculator`, `PayloadValidator`, `BasketBuilder`): validation, wiring,
    observability.
  - **Adapters** (`JsonPayload`, `TextFormatter`, `ReceiptSerializer`, `CLI`): translate between
    the outside world and the core.
- Composition over inheritance. One responsibility per class.
- All configuration goes through constructors. No global state, no class-level caches.
- Injected collaborators (logger, instrumenter, rules) are used only through their documented
  contracts (ADR 0008, ADR 0004).

## Code conventions

- Ruby 4.0 (see `.ruby-version`). Every file starts with `# frozen_string_literal: true`.
- Value objects use `Data.define` and validate their invariants on construction.
- Money is always `CheckoutTax::Money` (integer cents). Never `Float`, never `BigDecimal`.
- No runtime dependencies. Development and test gems only.
- No speculative code: future options are described in ADRs, not built in `lib/`.
- RuboCop must pass with the repository configuration. Don't disable cops inline without a
  comment explaining why.

## Testing

- RSpec. FactoryBot for payload hashes and domain objects.
- Test first: write the failing spec, then the implementation.
- Logger and instrumenter are replaced by strict doubles implementing only their contract
  methods.
- The reference baskets in `examples/` are fixed: CLI output must match `examples/*.txt` byte for
  byte.

## Process

- Small, atomic commits. Each commit contains the spec and the implementation, and leaves
  `bundle exec rake` green.
- Conventional Commits (`feat:`, `fix:`, `test:`, `docs:`, `chore:`, `ci:`, `refactor:`).
  Subject and body only, no trailers.
- When a change affects a decision, update its ADR in the same commit.
- Run commands inside the dev container (`bin/setup` prepares it).

## Definition of done

- `bundle exec rake` passes (specs + lint).
- README and ADRs describe what the code does.
- CHANGELOG updated for user-visible changes.
