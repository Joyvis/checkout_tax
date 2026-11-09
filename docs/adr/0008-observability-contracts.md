# 0008 — Observability contracts

- Status: Accepted
- Date: 2026-11-08

## Context

A caller sending bad data must show up on dashboards, not in a customer complaint. The host
already has a logging and monitoring stack, and it may be Rails, Hanami, Sinatra or something
custom. The library must work with all of them without depending on any.

## Decision

Two optional collaborators, injected through the `Calculator` constructor and used only through
these contracts:

| Collaborator | Contract | Default | Where the contract comes from |
|---|---|---|---|
| `logger` | `#warn(message)`, `#error(message)` | `CheckoutTax::NullLogger` | the interface of Ruby's `::Logger` |
| `instrumenter` | `#instrument(name, payload) { ... }` — runs the block and returns its value | `CheckoutTax::NullInstrumenter` | the `ActiveSupport::Notifications` convention |

`CheckoutTax::Telemetry` is the only object that talks to them.

- The constructor checks `respond_to?` and raises `ArgumentError` at boot when an object doesn't
  honour its contract.
- The specs use strict doubles that implement only these methods, so any use of a
  framework-specific method fails the suite.
- The two contracts don't have the same standing: the logger's is the interface of Ruby's
  `::Logger`, which every Ruby logging library follows; the instrumenter's is a convention — the
  most widely adopted one, since Ruby has no standard instrumentation API.
- The default logger is our own no-op `NullLogger`, not `Logger.new(IO::NULL)`: `logger` is a
  bundled gem since Ruby 4.0, so using it would add a runtime dependency.

### Events

| Event | Payload |
|---|---|
| `calculate.checkout_tax` | `item_count`, `correlation_id` |
| `invalid_payload.checkout_tax` | `error_codes`, `correlation_id` |

The library never measures time. The subscriber (APM agent, StatsD bridge, …) does.

### Logs

| Situation | Level |
|---|---|
| Receipt calculated | nothing (covered by `calculate.checkout_tax`) |
| Invalid payload | `warn` |
| Unexpected exception (bug) | `error` |

- `log_format: :json` (default) or `:logfmt`, chosen in the constructor.
  - JSON: `{"source":"checkout_tax","event":"invalid_payload","correlation_id":"abc-123","errors":[{"path":"items[0].unit_price","code":"invalid_format"}]}`.
    Log platforms index its fields directly (for example CloudWatch Logs Insights field
    discovery, metric filters and Embedded Metric Format; Datadog; Elastic; Loki).
  - logfmt: `source=checkout_tax event=invalid_payload correlation_id=abc-123 errors=items[0].unit_price:invalid_format`.
    For hosts whose formatter already wraps every line in JSON, where a JSON message would be
    escaped inside it.
- Never logged: the payload, descriptions or any field value. Only error paths and codes, the
  correlation id, and an exception's class and message.

### Correlation

`calculator.call(payload, correlation_id: "...")`. Optional; added to log lines and event payloads
when present; never generated. Named `correlation_id` because it promises nothing about HTTP
requests or distributed tracing; a host using OpenTelemetry passes its trace id here.

### Compatibility

| Host | logger | instrumenter |
|---|---|---|
| Rails | `Rails.logger` | `ActiveSupport::Notifications` |
| Hanami | the app logger | `Dry::Monitor::Notifications` (same `instrument` signature) |
| Sinatra, Grape, plain Ruby | `Logger.new($stdout)` (the `logger` gem) | an adapter (below) |

Adapter for tools without `instrument`, here a StatsD client:

```ruby
class StatsdInstrumenter
  def initialize(statsd) = @statsd = statsd

  def instrument(name, payload)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    yield
  ensure
    elapsed_ms = (Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000
    @statsd.timing(name, elapsed_ms)
  end
end
```

`CLOCK_MONOTONIC` measures elapsed time and is unaffected by wall-clock changes (NTP
corrections, a misconfigured system clock).

## Consequences

- No framework dependency, and zero configuration when observability isn't needed.
- The injected objects must be thread-safe (ADR 0009); the standard `Logger` and
  `ActiveSupport::Notifications` are.

## Alternatives considered

- **A metrics hook with counters only.** Duplicates what instrumentation subscribers already do.
- **Measuring latency inside the library** (benchmark script, built-in percentiles). The host's
  APM already measures it, across every service.
- **Logging every successful calculation.** Noise at checkout volume.
- **JSON only, or logfmt only.** Each one is the wrong default for some hosts.
