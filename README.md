# checkout_tax

Sales tax and import duty for checkout carts, with itemised receipts. A dependency-free Ruby gem.

- [Use case](#use-case)
- [How it was built](#how-it-was-built)
- [Overview](#overview)
- [Quick start](#quick-start)
- [How it works](#how-it-works)
- [API contract](#api-contract)
- [Usage](#usage)
- [Assumptions](#assumptions)
- [Design decisions](#design-decisions)
- [Limits and scaling](#limits-and-scaling)
- [Development](#development)
- [Project structure](#project-structure)

## Use case

**Problem.** A shop needs the taxes on a cart at checkout: basic sales tax and import duty, each
with its own exemptions and rounding, shown line by line on a receipt. A mistake here means a
wrong total at the moment the customer pays.

**Solution.** A small library that the shop's application calls with the cart's line items. It
validates the input, applies each tax rule, rounds per rule and returns an itemised receipt. It
has no runtime dependencies and is safe to share across threads.

**Result.** 127 specs, including byte-for-byte acceptance tests on reference baskets and a
concurrency spec; 10 architecture decision records; CI that runs specs, lint and the gem build on
every push.

## How it was built

Built with an AI coding agent in under four hours, with the engineering decisions kept in human
hands:

- **Decisions first.** The rules for the agent live in [AGENTS.md](AGENTS.md): three layers, no
  global state, money in integer cents, tests first. Every design choice is an
  [architecture decision record](docs/adr/). The agent reads them before changing behaviour and
  must propose a new ADR instead of silently contradicting one.
- **Tests as the contract.** Each change starts from a failing spec, and the reference baskets
  must match their expected receipts byte for byte.
- **Small, reviewable steps.** Atomic commits in Conventional Commits format, each one green
  (`bundle exec rake`): value objects, tax rules, policy, receipt, validation, adapters and CLI,
  then a hardening pass on input limits, text encoding and error messages.
- **Production habits from day one.** Dev container, CI with actions pinned to commit SHAs,
  Dependabot, a changelog and semantic versioning.

## Overview

At checkout, a shop needs the taxes on a cart before the customer pays. `checkout_tax` takes the
cart's line items and returns a receipt: each line with its tax included, the total sales taxes
and the total.

Two taxes apply:

- **Basic sales tax**, 10%, on every item except books, food and medical products.
- **Import duty**, 5%, on every imported item, with no exemptions.

For each tax, the amount on a shelf price is rounded **up** to the nearest 0.05.

The gem is meant to be embedded in an existing application (Rails, Hanami, plain Ruby, a
background job). It has no runtime dependencies, no global state, and it is safe to share across
threads. A small CLI runs it standalone.

## Quick start

Pick one environment, then print the three reference receipts.

**Dev container** (DevPod, or VS Code "Reopen in Container"). Setup runs automatically.

```sh
devpod up .
devpod ssh checkouttax          # `devpod list` shows the workspace name
```

**Docker only**

```sh
docker build -t checkout_tax .
docker run --rm checkout_tax                                  # specs + lint
docker run --rm checkout_tax exe/checkout_tax examples/basket_1.json
```

**Local Ruby.** Install the version in [`.ruby-version`](.ruby-version) (rbenv, asdf or mise read
it), then:

```sh
bin/setup                       # checks Ruby, installs gems, runs specs + lint
```

Then:

```sh
$ exe/checkout_tax examples/basket_1.json
2 book: 24.98
1 music CD: 16.49
1 chocolate bar: 0.85
Sales Taxes: 1.50
Total: 42.32

$ exe/checkout_tax examples/basket_2.json
1 imported box of chocolates: 10.50
1 imported bottle of perfume: 54.65
Sales Taxes: 7.65
Total: 65.15

$ exe/checkout_tax examples/basket_3.json
1 imported bottle of perfume: 32.19
1 bottle of perfume: 20.89
1 packet of headache pills: 9.75
3 imported boxes of chocolates: 35.55
Sales Taxes: 7.90
Total: 98.38
```

`bundle exec rake` runs the full suite (specs + lint). The acceptance specs in
[`spec/acceptance/cli_spec.rb`](spec/acceptance/cli_spec.rb) run the executable against
[`examples/`](examples/) and compare the output with the expected receipts byte for byte.

## How it works

```mermaid
flowchart LR
  subgraph Callers
    HOST["Host application"]
    CLI["exe/checkout_tax"]
  end
  subgraph Adapters
    JP["JsonPayload<br/>size check, JSON.parse"]
    TF["TextFormatter"]
    RS["ReceiptSerializer"]
  end
  subgraph Application
    CALC["Calculator#call"]
    PV["PayloadValidator"]
    BB["BasketBuilder"]
    TEL["Telemetry"]
  end
  subgraph Domain
    RB["ReceiptBuilder"]
    TP["TaxPolicy"]
    RULES["BasicSalesTax<br/>ImportDuty"]
  end
  CLI --> JP
  HOST --> JP
  HOST -->|Hash| CALC
  JP --> CALC
  CALC --> PV
  CALC --> BB
  CALC --> RB
  RB --> TP --> RULES
  CALC -.-> TEL
  CALC -->|Receipt| TF
  CALC -->|Receipt| RS
```

1. `JsonPayload.parse` rejects bodies over the byte limit, then parses JSON. Callers that already
   hold a Hash skip this step.
2. `Calculator#call` validates the payload and collects **every** problem. Invalid input raises
   `CheckoutTax::InvalidPayloadError`; nothing is computed.
3. `BasketBuilder` turns the payload into immutable domain objects (`LineItem`, `Money`).
4. `ReceiptBuilder` computes each line independently: for every rule that applies, the rule's
   amount on the unit price is rounded up to 0.05; the unit tax is their sum; the line total is
   (unit price + unit tax) × quantity. Totals are sums of the lines.
5. `TextFormatter` or `ReceiptSerializer` renders the receipt. `Telemetry` reports events and logs
   to the host's tools.

The layers and the reasons behind them are in [ADR 0001](docs/adr/0001-library-architecture-and-dependencies.md).

## API contract

**Request.** Copy this template to try your own basket:

```json
{
  "items": [
    {
      "reference": "line-1",
      "description": "imported bottle of perfume",
      "quantity": 1,
      "unit_price": "27.99",
      "tax_class": "general",
      "imported": true
    }
  ]
}
```

| Field | Rule |
|---|---|
| `items` | array, 1 to `max_items` entries (default 1,000) |
| `description` | non-blank UTF-8 string, printed as-is on the receipt; no line breaks, other control characters or text-direction marks |
| `quantity` | integer from 1 to 1,000,000,000 |
| `unit_price` | string with two decimals, from `"0.00"` to `"999999999.99"` |
| `tax_class` | `books`, `food`, `medical` or `general` — map your catalog categories to these |
| `imported` | `true` or `false` |
| `reference` | optional string, echoed back so you can match lines to your cart |

Unknown fields are ignored. Keys may be strings or symbols.

**Response** (`CheckoutTax::ReceiptSerializer.call(receipt)`), lines in request order:

```json
{
  "items": [
    {
      "reference": "line-1",
      "description": "imported bottle of perfume",
      "quantity": 1,
      "unit_price": "27.99",
      "unit_tax": "4.20",
      "line_total": "32.19"
    }
  ],
  "sales_taxes": "4.20",
  "total": "32.19"
}
```

**Errors.** Expected errors inherit from `CheckoutTax::Error` and render the same envelope with
`#to_h`:

```json
{
  "error": {
    "code": "invalid_payload",
    "message": "payload has 1 error: items[0].tax_class must be one of: books, food, medical, general",
    "details": [
      { "path": "items[0].tax_class", "code": "unknown_value", "message": "must be one of: books, food, medical, general" }
    ]
  }
}
```

Top-level codes: `invalid_payload`, `malformed_json`, `payload_too_large`. Detail codes and the
full contract are in [ADR 0007](docs/adr/0007-input-contract-and-validation.md). Any exception that
isn't a `CheckoutTax::Error` is a bug: it is logged and re-raised unchanged.

## Usage

### Library

```ruby
# Gemfile
gem "checkout_tax", path: "../checkout_tax"     # or git: "<repository URL>", tag: "v0.1.0"
```

```ruby
require "checkout_tax"

calculator = CheckoutTax::Calculator.new          # build once, share across threads

payload = CheckoutTax::JsonPayload.parse(request_body)
receipt = calculator.call(payload, correlation_id: "req-42")

receipt.total.to_s                                # => "32.19"
CheckoutTax::ReceiptSerializer.call(receipt)      # => response Hash
CheckoutTax::TextFormatter.render(receipt)        # => printed receipt
```

Every constructor argument is optional:

| Argument | Default | |
|---|---|---|
| `logger:` | `CheckoutTax::NullLogger` | anything with `#warn` and `#error` |
| `instrumenter:` | `CheckoutTax::NullInstrumenter` | anything with `#instrument(name, payload) { }` |
| `log_format:` | `:json` | or `:logfmt` |
| `max_items:` | `1_000` | |
| `rules:` | `CheckoutTax::Calculator::DEFAULT_RULES` | objects with `#applies_to?(item)` and `#rate` |

`JsonPayload.parse(body, max_bytes: 1_000_000)` takes the byte limit.

### CLI

```text
Usage: checkout_tax [--format text|json] [--correlation-id ID] [FILE]
```

Reads the basket from `FILE`, or from stdin when no file is given.

| Exit code | Meaning |
|---|---|
| 0 | receipt printed |
| 1 | input rejected (invalid payload, malformed JSON, file not found) |
| 2 | usage error |
| 3 | internal error |

### Rails

```ruby
# config/initializers/checkout_tax.rb
Rails.application.config.x.checkout_tax = CheckoutTax::Calculator.new(
  logger: Rails.logger,
  instrumenter: ActiveSupport::Notifications,
  max_items: Integer(ENV.fetch("CHECKOUT_TAX_MAX_ITEMS", CheckoutTax::Calculator::DEFAULT_MAX_ITEMS))
)

# Latency and error rates, e.g. with a StatsD client:
ActiveSupport::Notifications.subscribe("calculate.checkout_tax") do |event|
  StatsD.measure("checkout_tax.calculate", event.duration)
end
```

```ruby
# app/controllers/checkout_taxes_controller.rb
class CheckoutTaxesController < ApplicationController
  # Authenticate and authorise the caller as for any other endpoint.

  def create
    payload = CheckoutTax::JsonPayload.parse(request.raw_post)
    receipt = Rails.configuration.x.checkout_tax.call(payload, correlation_id: request.request_id)
    render json: CheckoutTax::ReceiptSerializer.call(receipt)
  rescue CheckoutTax::Error => e
    render json: e.to_h, status: :unprocessable_content
  end
end
```

### Hanami

```ruby
# config/providers/checkout_tax.rb
Hanami.app.register_provider(:checkout_tax) do
  start do
    register "checkout_tax.calculator", CheckoutTax::Calculator.new(
      logger: target["logger"],
      instrumenter: Dry::Monitor::Notifications.new(:checkout_tax)
    )
  end
end
```

`Dry::Monitor::Notifications#instrument` has the signature the contract expects.

### Sinatra, Grape or plain Ruby

```ruby
require "logger"                    # the `logger` gem; bundled, not default, since Ruby 4.0

CALCULATOR = CheckoutTax::Calculator.new(logger: Logger.new($stdout))
```

For metrics without `ActiveSupport::Notifications`, write an adapter with an `instrument` method;
[ADR 0008](docs/adr/0008-observability-contracts.md#compatibility) has a ten-line StatsD example.

Behind HTTP, cap the request body **before** it reaches the application — at the proxy (for
example nginx `client_max_body_size`) or in a Rack middleware. By the time a controller runs, Rack
has already read the body, and Rails parses JSON bodies on its own (for example to log
parameters), so `JsonPayload`'s byte limit can't protect that path.

### Configuration from the environment

The gem never reads environment variables. Read them in your application and pass the values in,
as in the Rails example: `CHECKOUT_TAX_MAX_ITEMS` → `max_items:`, and a byte limit of your choice →
`JsonPayload.parse(body, max_bytes:)`.

### Logs and events

| Situation | Event | Log |
|---|---|---|
| Receipt calculated | `calculate.checkout_tax` (`item_count`, `correlation_id`) | none |
| Invalid payload | `invalid_payload.checkout_tax` (`error_codes`, `correlation_id`) | `warn` |
| Bug | — | `error`, then re-raised |

Log lines never contain payload values, only error paths and codes:

```json
{"source":"checkout_tax","event":"invalid_payload","correlation_id":"req-42","errors":[{"path":"items[0].quantity","code":"out_of_range"}]}
```

## Assumptions

What the rules state, what we assumed, and where each would change.

| Element | Stated in the rules? | Could change in practice? | Where the change happens |
|---|---|---|---|
| Basic sales tax of 10% | yes | yes (law) | `TaxRules::BasicSalesTax.new(rate:)` |
| Books, food and medical products exempt | yes | yes | `TaxRules::BasicSalesTax.new(exempt:)` |
| Import duty of 5%, no exemptions | yes | yes | `TaxRules::ImportDuty.new(rate:)` |
| The set of taxes | yes | yes (another jurisdiction) | `Calculator.new(rules:)`, a new rule class |
| Rounding up to the nearest 0.05 | yes | rarely | `Money#percent_rounded_up` |
| Receipt layout | yes | yes | `TextFormatter` |
| Rounding per tax, not on the combined rate | **no**, assumed ([ADR 0005](docs/adr/0005-rounding.md)) | — | `TaxPolicy` |
| Rounding per unit, then × quantity | implied by the reference receipts ([ADR 0005](docs/adr/0005-rounding.md)) | — | `ReceiptBuilder` |
| How products are classified | **no**, assumed: the caller sends a `tax_class` ([ADR 0003](docs/adr/0003-tax-classification.md)) | — | the caller's mapping |
| "Imported" as a yes/no flag | yes, simplified ([ADR 0003](docs/adr/0003-tax-classification.md)) | yes (origin/destination rules) | a new contract version |
| One currency, two decimals | **no**, assumed ([ADR 0006](docs/adr/0006-money-representation.md)) | yes | a new contract version |
| Cart data travels in the request | **no**, assumed ([ADR 0002](docs/adr/0002-stateless-requests-no-repositories.md)) | — | a repository, if ever needed |

Likely changes are local — a constructor argument or a new class — rather than configurable at
runtime. [ADR 0004](docs/adr/0004-tax-rules-as-composable-objects.md) explains why.

## Design decisions

| ADR | Decision |
|---|---|
| [0001](docs/adr/0001-library-architecture-and-dependencies.md) | A dependency-free gem in three layers; the core never sees JSON, HTTP or frameworks |
| [0002](docs/adr/0002-stateless-requests-no-repositories.md) | Line items travel in the request; no cart or product lookups |
| [0003](docs/adr/0003-tax-classification.md) | Our own tax class vocabulary; `imported` as an independent flag |
| [0004](docs/adr/0004-tax-rules-as-composable-objects.md) | One small object per tax, injected; no rule engine |
| [0005](docs/adr/0005-rounding.md) | Round each tax separately, per unit |
| [0006](docs/adr/0006-money-representation.md) | Money as integer cents; strings in JSON |
| [0007](docs/adr/0007-input-contract-and-validation.md) | Request, response and error contract; every error reported at once; SemVer |
| [0008](docs/adr/0008-observability-contracts.md) | Logger and instrumenter by contract; JSON or logfmt logs |
| [0009](docs/adr/0009-configuration-limits-and-thread-safety.md) | Constructor configuration, size limits, thread safety |
| [0010](docs/adr/0010-capacity-and-scaling.md) | Capacity measurements, scaling out, and what very large carts would need |

## Limits and scaling

- Defaults: 1,000 items and 1 MB of JSON per request, both configurable. Behind HTTP, also cap the
  body size at the proxy or in Rack ([see Rails](#rails)).
- At those limits a calculation takes a few milliseconds and well under 10 MB of memory (measured
  in [ADR 0010](docs/adr/0010-capacity-and-scaling.md)). Latency percentiles come from your
  monitoring through the `calculate.checkout_tax` event.
- No state between calls: scale out with more processes, threads or instances.
- Carts beyond the limits are out of scope; ADR 0010 describes how the gem would handle them while
  still issuing the whole receipt itself.

## Development

- Environment: the dev container (DevPod or VS Code) built from the [`Dockerfile`](Dockerfile), or
  a local Ruby matching `.ruby-version`. Docker and DevPod are development tooling, not a
  deployment target. Any OCI-compatible runtime should work (tested with Docker); with DevPod and
  Podman, `devpod provider set-options docker -o DOCKER_PATH=podman`.
- `bundle exec rake`: specs and lint. CI runs them on every push and pull request, and builds the
  gem.
- Dependabot keeps development gems, GitHub Actions and the base image current. A base image bump
  must come with a matching `.ruby-version` change; `bin/setup` refuses a mismatch.
- How to propose and make changes: [CONTRIBUTING.md](CONTRIBUTING.md). Rules for coding agents:
  [AGENTS.md](AGENTS.md).
- Releases: [CHANGELOG.md](CHANGELOG.md). Versions follow SemVer over the API contract; while in
  `0.x`, a minor release may break it.

## Project structure

```text
lib/checkout_tax/
  money.rb, tax_class.rb, line_item.rb, basket.rb    domain values
  tax_rules/                                         BasicSalesTax, ImportDuty
  tax_policy.rb, receipt.rb, receipt_builder.rb      tax and receipt computation
  calculator.rb                                      public entry point
  payload_validator.rb, basket_builder.rb, errors.rb input contract
  telemetry.rb, log_line.rb, null_collaborators.rb   logs and events
  json_payload.rb, text_formatter.rb,
  receipt_serializer.rb, cli.rb                      adapters
exe/checkout_tax                                     command-line entry point
examples/                                            reference baskets and expected receipts
spec/                                                unit, acceptance and concurrency specs
docs/adr/                                            architecture decision records
bin/setup                                            development setup
```

## License

[MIT](LICENSE)
