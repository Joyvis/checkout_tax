# 0010 — Capacity and scaling

- Status: Accepted
- Date: 2026-11-08

## Context

The calculation runs synchronously on the checkout confirmation screen: the customer needs the
taxed total before paying. Whatever the host does to load the cart (database, cache) already
dominates latency. The library must add little, and must survive unexpected input sizes.

## Decision

### Assumptions

- Typical cart: up to 100 items.
- Limits: 1,000 items and 1 MB of JSON, both configurable (ADR 0009).
- The calculation is CPU-only: no I/O, no network, no shared state.

### Measurements

Parsing a payload and building one value object per item. Ruby 4.0.9 in the dev container
(aarch64 Linux on Apple Silicon), median of three runs. Memory counts the parsed hashes and the
value objects, not the JSON string itself.

| Items | Payload | Memory after parsing | Time |
|---|---|---|---|
| 1,000 | 137 KB | 0.4 MB | 2 ms |
| 10,000 | 1.4 MB | 4.2 MB | 17 ms |
| 100,000 | 14 MB | 42 MB | 232 ms |

Memory grows linearly at about three times the payload size, which is why the byte limit is
checked before parsing. At the default limits, a request costs a few milliseconds and well
under 10 MB.

Latency percentiles (p50, p99) are not computed by the library; the host's monitoring measures
them through the `calculate.checkout_tax` event (ADR 0008).

### Scaling out

The library holds no state between calls, so more processes, threads or instances scale it
linearly, with no coordination.

### Scope

The library always issues the **complete** receipt itself, for carts within the limits. Carts
beyond the limits are out of scope.

## Evolution, if very large carts are ever needed

The core — one line computed independently of the others (ADR 0005), totals as sums — stays the
same in every option below. What changes is how data arrives and leaves:

1. **Input by reference.** The caller sends a file location or an ID instead of the items; the
   library reads them through a repository (ADR 0002).
2. **Streaming.** Items read one at a time (for example JSON Lines), so memory stays constant.
3. **Asynchronous processing.** The request returns a job ID; a worker computes the receipt; the
   caller polls or receives a webhook.

Together these keep the library as the single issuer of the receipt.

## Alternatives considered

- **The caller splits the cart into chunks and adds up partial receipts.** Rejected:
  1. receipt assembly would be duplicated on the caller's side — two sources of truth that drift;
  2. a failed chunk needs retries, idempotency and all-or-nothing handling;
  3. a deploy in the middle of a run computes chunks with different rule versions;
  4. no single receipt issued by the tax library exists for audit;
  5. line order must be rebuilt after parallel processing.
- **Tax computed incrementally as items are added to the cart.** Valid for a host to adopt, but
  the receipt would again be assembled outside the library.
