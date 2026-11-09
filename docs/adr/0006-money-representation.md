# 0006 — Money representation

- Status: Accepted
- Date: 2026-11-08

## Context

Binary floating point can't represent values such as 0.05 exactly; errors accumulate across
lines and taxes. Rounding to the nearest 0.05 must be exact.

## Decision

- `CheckoutTax::Money` is an immutable value object over **integer cents**.
  `"12.49"` → `Money(cents: 1249)`.
- Arithmetic, percentages, rounding up to the nearest 5 cents and formatting (`"12.49"`) live on
  `Money`.
- In JSON, money travels as strings with two decimals. Never as JSON numbers.
- One implicit currency, owned by the caller. No `currency` field.

## Consequences

- Exact, fast and thread-safe arithmetic using only core Ruby.
- Rounding up to 0.05 is integer arithmetic: ceil to the next multiple of 5 cents.
- Supporting several currencies later means a contract change (minor units and rounding differ
  per currency).

## Alternatives considered

- **`BigDecimal`.** The classic Ruby choice, but it is a bundled gem since Ruby 3.4 and would have
  to be declared as a runtime dependency.
- **`Float`.** Inexact.
- **A `currency` field now.** Brings per-currency rules no requirement asks for.
