# 0009 — Configuration, limits and thread safety

- Status: Accepted
- Date: 2026-11-08

## Context

The library runs inside multi-threaded hosts (for example Puma) and receives data from other
systems, so it needs guardrails against oversized input and must never mix one checkout's data
with another's.

## Decision

### Configuration

Everything is passed to constructors. There is no global configuration and no state shared
between instances.

```ruby
calculator = CheckoutTax::Calculator.new(
  logger:       Rails.logger,                     # default: discards everything
  instrumenter: ActiveSupport::Notifications,     # default: CheckoutTax::NullInstrumenter
  rules:        CheckoutTax::Calculator::DEFAULT_RULES,
  max_items:    1_000,                            # CheckoutTax::Calculator::DEFAULT_MAX_ITEMS
  log_format:   :json                             # or :logfmt
)

hash = CheckoutTax::JsonPayload.parse(body, max_bytes: 1_000_000) # JsonPayload::DEFAULT_MAX_BYTES
```

The library never reads environment variables. The host does, and injects the result:

```ruby
max_items: Integer(ENV.fetch("CHECKOUT_TAX_MAX_ITEMS", CheckoutTax::Calculator::DEFAULT_MAX_ITEMS))
```

### Limits

| Limit | Default | Checked | Error code |
|---|---|---|---|
| `max_bytes` | 1,000,000 bytes | before `JSON.parse` | `payload_too_large` |
| `max_items` | 1,000 items | before building domain objects | `too_many_items` |

The byte limit is checked first because parsing is where memory is spent (ADR 0010).

`max_bytes` protects callers that hand the library a raw body directly: jobs, queue consumers, the
CLI (which reads at most `max_bytes + 1` bytes). Behind HTTP it comes too late: the server has
already read the body, and frameworks such as Rails may parse JSON bodies themselves before the
controller runs. There, the body size must be capped before the application — at the proxy or in
a Rack middleware.

### Thread safety

- Value objects (`Money`, `LineItem`, `Basket`, `Receipt`) are immutable `Data` instances.
- `Calculator` keeps only its constructor arguments and never changes them; each call works on
  local variables. One instance, built at boot, can serve every thread.
- No class-level caches or memoisation.
- A concurrency spec runs many threads through one shared `Calculator`, each with a different
  cart, and checks that each thread gets exactly its own receipt.
- Injected collaborators must be thread-safe themselves; that is the host's responsibility.

## Consequences

- Tests build instances with different settings side by side.
- Changing a limit in production is an environment change in the host, not a code change here.

## Alternatives considered

- **Global configuration** (`CheckoutTax.configure { ... }`). Familiar from Rails initializers,
  but it is shared mutable state and needs extra care under threads.
- **The library reading ENV itself.** Hidden inputs, harder to test.
