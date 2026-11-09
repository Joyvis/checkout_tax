# 0004 — Tax rules as composable objects

- Status: Accepted
- Date: 2026-11-08

## Context

Two taxes apply: a basic sales tax of 10% on everything except books, food and medical
products, and an import duty of 5% on every imported item. Rates and exemptions are the kind of
thing that changes by law, and another tax may be added someday.

## Decision

- One small object per tax, sharing a contract of two methods:
  - `applies_to?(item)` → boolean
  - `rate` → integer percentage
- `BasicSalesTax.new(rate: 10, exempt: %i[books food medical])` — applies unless the item's tax
  class is exempt.
- `ImportDuty.new(rate: 5)` — applies to imported items.
- `Calculator.new(rules: [...])` accepts any set of objects honouring the contract. The default,
  `Calculator::DEFAULT_RULES`, is the set above.
- Rules don't inherit from each other or from a base class.

## Change strategy

The specification defines one fixed rule set. It doesn't say the rules never change, and that
isn't the reason for what follows. The rule is: likely changes should be **local** — a
constructor argument or one new class — rather than **configurable at runtime**.

| Change | Where it happens |
|---|---|
| A rate changes | constructor argument |
| The exempt classes change | constructor argument of `BasicSalesTax` |
| A new tax | a new class honouring the contract, added to `rules:` |
| A jurisdiction without import duty | `rules:` without `ImportDuty` (and see ADR 0003 on `imported`) |

## Consequences

- Adding a tax doesn't touch existing rules or the calculator.
- Each rule is tested on its own with a handful of examples.

## Alternatives considered

- **Configurable rules with include/exclude category lists** (`only: [...]` / `except: [...]`,
  supplied as data). No consumer needs the `only` form today, it would force the tax class
  vocabulary (ADR 0003) to become open and configurable, and it brings rules about the rules
  (both lists at once? an empty list? an unknown class?). Custom rules are already possible by
  implementing the two-method contract.
- **Rules sent in the payload.** A rule engine: hard to validate, and it moves tax policy to every
  caller.
- **A base `TaxRule` class with subclasses.** Inheritance adds coupling and nothing the
  two-method contract doesn't already give.
