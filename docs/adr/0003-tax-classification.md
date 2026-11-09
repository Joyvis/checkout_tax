# 0003 — Tax classification

- Status: Accepted
- Date: 2026-11-08

## Context

Basic sales tax exempts books, food and medical products. The library has to know which items
fall into those groups. Catalog categories belong to the caller and change over time
(renames, splits, merges).

## Decision

- Each line item carries a `tax_class` from this library's own vocabulary:
  `books`, `food`, `medical`, `general`.
- The vocabulary is part of the API contract. The caller maps its catalog categories to it.
- An unknown `tax_class` is a validation error. There is no fallback class.
- Each line item carries `imported`, a strict boolean, independent of `tax_class`. It belongs to
  the product (a SKU is domestic or imported) and is filled by the caller.

## Consequences

- A catalog rename upstream ("food" → "groceries") can't change how much tax is charged; only a
  contract change can.
- Guessing never happens: a wrong or missing class fails loudly instead of charging the wrong
  amount.
- Tax class and origin are orthogonal, so invalid combinations (an item that is both a book and
  food) can't be expressed.

## Scope note on `imported`

`imported` is a simplification. Real tax engines take ship-from and ship-to addresses and derive
the jurisdiction and its rules. That generalisation — addresses, jurisdictions, per-region rules
— is a different product. Supporting a jurisdiction without import duty means a new contract
version, not a configuration flag.

## Alternatives considered

- **Rules keyed on the caller's category names or IDs.** Couples tax behaviour to another
  system's taxonomy; renames silently change taxes.
- **"Imported" as a category.** Items would need several categories, plus rules to forbid
  invalid combinations.
- **A `basic_tax_exempt: true` flag in the payload.** Moves the tax rule itself to the caller.
- **Opaque codes (`TX-BOOKS-001`).** Harder to read in payloads and logs, with no benefit at this
  vocabulary size.
