# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/) over the API contract described in
[ADR 0007](docs/adr/0007-input-contract-and-validation.md). While in `0.x`, a minor release may
contain breaking changes; they are listed under "Changed" or "Removed".

## [0.1.0] - 2026-11-08

### Added

- `CheckoutTax::Calculator`: computes a receipt from cart line items, applying basic sales tax
  (10%, books, food and medical products exempt) and import duty (5%), each rounded up to the
  nearest 0.05 per unit.
- Tax rules as injectable objects (`TaxRules::BasicSalesTax`, `TaxRules::ImportDuty`) with
  configurable rates and exemptions.
- Input contract with full validation: every problem reported at once with path, code and
  message; one error envelope for all library errors.
- Limits: 1,000 items and 1 MB per payload, quantity up to 1,000,000,000, unit price up to
  999999999.99.
- Optional logger and instrumenter, used only through documented contracts; JSON or logfmt log
  lines that never include payload values.
- Adapters: `JsonPayload`, `TextFormatter`, `ReceiptSerializer`.
- `exe/checkout_tax` CLI with text and JSON output and documented exit codes.
- Reference baskets in `examples/` with byte-for-byte acceptance specs.
- Dev container, CI (specs, lint, gem build) and Dependabot.

[0.1.0]: #010---2026-11-08
