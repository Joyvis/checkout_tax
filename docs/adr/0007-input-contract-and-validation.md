# 0007 — Input contract and validation

- Status: Accepted
- Date: 2026-11-08

## Context

Payloads come from another system. A bug in the code that generates them must produce an
explicit, actionable error — never a wrong receipt.

## Decision

### Request

```json
{
  "items": [
    {
      "reference": "line-7",
      "description": "imported boxes of chocolates",
      "quantity": 3,
      "unit_price": "11.25",
      "tax_class": "food",
      "imported": true
    }
  ]
}
```

| Field | Rule |
|---|---|
| `items` | array, not empty, at most `max_items` entries (ADR 0009) |
| `description` | UTF-8 string, not blank, no control characters (newlines included) or text-direction marks |
| `quantity` | integer from 1 to 1,000,000,000 |
| `unit_price` | string matching `^\d+\.\d{2}$`, from `"0.00"` to `"999999999.99"` |
| `tax_class` | one of `books`, `food`, `medical`, `general` (ADR 0003) |
| `imported` | `true` or `false` exactly |
| `reference` | optional; a UTF-8 string when present; echoed back, otherwise not validated |

- The library takes the payload as a Hash with string keys (as `JSON.parse` returns it) or symbol
  keys (as Ruby callers often write it). Only keys are normalised; values must match the contract.
- Unknown fields are ignored, so callers can forward their own cart objects.
- `description` is printed verbatim on the receipt: it is a purchase-time snapshot, and the
  caller controls wording such as plurals.
- Text must be valid UTF-8 (plain ASCII in any encoding is fine). Invalid bytes are a caller error
  (`invalid_encoding`), not a bug in the library.
- Control characters are rejected because a newline in a description would inject fake lines
  into the text receipt (`"book\nTotal: 0.00"`). Unicode text-direction marks (U+202A–U+202E,
  U+2066–U+2069) are rejected too: they can make a receipt display something other than what it
  contains. Other invisible characters, such as the joiner used in emoji, are allowed.
- Quantity and price have upper bounds far above any real cart. Ruby integers don't overflow, but
  converting and formatting numbers with hundreds of thousands of digits is expensive: a 1 MB
  payload with one such number took about 0.2 s of CPU, a hundred times a normal request. The
  price bound is checked on the string's length, so an oversized number is never converted.

### Response

```json
{
  "items": [
    {
      "reference": "line-7",
      "description": "imported boxes of chocolates",
      "quantity": 3,
      "unit_price": "11.25",
      "unit_tax": "0.60",
      "line_total": "35.55"
    }
  ],
  "sales_taxes": "1.80",
  "total": "35.55"
}
```

Items keep the request order. `reference` appears only when it was sent.

### Validation layers

1. `JsonPayload`: payload larger than `max_bytes` → `payload_too_large`; invalid JSON →
   `malformed_json`. Raises `MalformedPayloadError`.
2. `PayloadValidator`: every rule above. **All** errors are collected, not only the first.
   Raises `InvalidPayloadError`, whose `#details` lists `path`, `code` and `message`.
   Codes: `invalid_type`, `missing`, `empty`, `too_many_items`, `blank`, `invalid_encoding`,
   `invalid_characters`,
   `out_of_range`, `invalid_format`, `unknown_value`. When `items` itself is wrong (missing, not an
   array, empty, too many), the items aren't inspected.
3. Domain value objects check their own invariants, so invalid objects can't exist even when the
   library is used without JSON.

### Error envelope

Every library error renders the same envelope through `#to_h`:

```json
{
  "error": {
    "code": "invalid_payload",
    "message": "payload has 2 errors: items[0].unit_price must be a decimal string with 2 places; items[2].tax_class must be one of: books, food, medical, general",
    "details": [
      { "path": "items[0].unit_price", "code": "invalid_format", "message": "must be a decimal string with 2 places" },
      { "path": "items[2].tax_class", "code": "unknown_value", "message": "must be one of: books, food, medical, general" }
    ]
  }
}
```

A `MalformedPayloadError` uses its own code (`payload_too_large` or `malformed_json`), a message,
and an empty `details` list.

### Errors and bugs

- Expected errors inherit from `CheckoutTax::Error`. Callers rescue that class (for example,
  HTTP 422).
- Any other exception is a bug. It is logged at `error` and re-raised unchanged, so the host's
  error tracker receives the real class and backtrace (for example, HTTP 500). Exceptions are
  never swallowed and a partial receipt is never returned.

### Versioning

The contract follows Semantic Versioning. Breaking changes: removing or renaming a field or a tax
class, changing a validation so that previously valid input fails, changing the error envelope or
a public method signature.

- The gem starts at `0.1.0`. While in `0.x`, a minor release may break the contract and says so
  in the CHANGELOG; a patch release never does.
- `1.0.0` comes when the first production integration has validated the contract: payload, tax
  classes, error envelope and default limits.

## Alternatives considered

- **Reject unknown fields.** Stricter, but forces callers to strip their own objects first.
- **Stop at the first error.** Makes fixing a broken generator a one-error-per-attempt loop.
- **`product_id` as the line identifier.** Items may be services, and the same product can appear
  on two lines. `item_id` was rejected too: it suggests an identifier owned by this library.
