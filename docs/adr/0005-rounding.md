# 0005 — Rounding

- Status: Accepted
- Date: 2026-11-08

## Context

For a tax rate of n%, a shelf price p carries np/100 of tax, rounded **up** to the nearest 0.05.
Two questions are left open: whether rounding happens per tax or on the combined rate, and
whether it happens per unit or per line.

## Decision

- **Per tax.** Each applicable rule computes `unit_price × rate / 100` and rounds it up to the
  nearest 0.05 on its own. The rounded amounts are summed into the unit tax.
- **Per unit.** Tax is computed on the unit price, then multiplied by the quantity.

## Evidence

Per unit is confirmed by the reference data. Three imported boxes of chocolates at 11.25:

- per unit: 11.25 × 5% = 0.5625 → 0.60; line = 3 × (11.25 + 0.60) = **35.55** (expected)
- per line: 33.75 × 5% = 1.6875 → 1.70; line = 33.75 + 1.70 = 35.45

Per tax versus combined rate is **not** settled by the reference data: all reference baskets give
the same result either way. They diverge, for example, on an imported `general` item at 1.10:

- per tax: 0.11 → 0.15, plus 0.055 → 0.10, unit tax **0.25**
- combined: 0.165 → **0.20**

We chose per tax because import duty is described as an additional sales tax with its own rate,
and because each rule owning its rounding keeps rules independent (ADR 0004).

## Consequences

- Every line is computed independently of every other line; totals are plain sums.
- Rounding lives in one place (`Money`, ADR 0006).

## Alternatives considered

- **Combined rate, one rounding.** Charges slightly less in some cases and makes the calculator
  aware of every rule at once.
