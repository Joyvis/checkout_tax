# 0001 — Library architecture and dependencies

- Status: Accepted
- Date: 2026-11-08

## Context

Tax is calculated at checkout, inside an application that already owns carts, authentication
and infrastructure. That application needs a step that takes the cart's line items, applies
taxes and hands back a receipt. It may be a Rails or Hanami app, a plain Ruby service, a
background job or a dedicated endpoint — we can't know which.

## Decision

- Ship a plain Ruby library, packaged as a gem. Runtime: Ruby standard library only.
- Three layers, dependencies pointing inward:

  | Layer | Objects | Knows about |
  |---|---|---|
  | Domain | `Money`, `TaxClass`, `LineItem`, `Basket`, `Receipt`, `BasicSalesTax`, `ImportDuty`, `TaxPolicy`, `ReceiptBuilder` | nothing outside itself |
  | Application | `Calculator`, `PayloadValidator`, `BasketBuilder`, `Telemetry`, `LogLine`, `NullLogger`, `NullInstrumenter` | domain, injected logger/instrumenter |
  | Adapters | `JsonPayload`, `TextFormatter`, `ReceiptSerializer`, `CLI` | JSON, text, stdin/stdout |

- The public entry point is `CheckoutTax::Calculator#call`, which takes an already-parsed Hash.
  JSON parsing lives in the `JsonPayload` adapter, so callers that already hold a Hash skip it.
- HTTP endpoints, Rails controllers and microservice wrappers are integration paths documented in
  the README, not code in this repository.
- `exe/checkout_tax` is a CLI for standalone local use, for checking the reference baskets, and
  as a minimal integration example (JSON in → core → formatted out). Production callers use the
  library API.
- Development and test tools only: RSpec, FactoryBot, RuboCop, rubocop-rspec, Rake.

## Consequences

- Any Ruby application embeds the gem with one Gemfile line and inherits no transitive
  dependencies.
- The domain is testable without I/O, JSON or doubles.
- An HTTP or queue integration is a new adapter; the core doesn't change.

## Alternatives considered

- **Standalone service with an HTTP server.** Without a framework this means writing an HTTP
  layer by hand, and it duplicates authentication and infrastructure the host already has.
- **Plain project without a gemspec.** Integrating it would mean copying code into the host,
  which then drifts with no version to track it.
