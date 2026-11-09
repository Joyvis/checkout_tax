# 0002 — Stateless requests, no repositories

- Status: Accepted
- Date: 2026-11-08

## Context

The caller already holds the cart when it asks for taxes. The library could either receive the
line items or receive a cart ID and fetch the cart itself through an injected repository.

## Decision

- Line items travel in the request. The library never fetches a cart, product or rate.
- No cart, product or tax-rate repositories.

## Consequences

- No second read of data the caller already has, and no window in which the cart changes between
  the caller's read and ours (tax computed on a stale cart).
- No coupling to where carts or products are stored.
- Tests pass payloads directly; no mocks of storage.
- This is the model used by hosted tax services: line items in, taxed line items out.

## When this changes

A repository earns its place when the library must fetch data it doesn't receive. Two foreseeable
cases:

- Rates that vary by jurisdiction or effective date → a `TaxRateRepository` injected into the
  rules.
- Input by reference (a file or an ID) for very large carts → see ADR 0010.

## Alternatives considered

- **`cart_id` + injected `CartRepository`.** Shows integration with a cart system, but adds a
  layer no requirement uses and creates the double-read and stale-data problems above.
