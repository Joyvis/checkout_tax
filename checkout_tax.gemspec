# frozen_string_literal: true

require_relative "lib/checkout_tax/version"

Gem::Specification.new do |spec|
  spec.name = "checkout_tax"
  spec.version = CheckoutTax::VERSION
  spec.authors = ["Joyvis Santana"]

  spec.summary = "Sales tax and import duty for checkout carts, with itemised receipts."
  spec.description = "Takes cart line items, applies basic sales tax and import duty with " \
                     "per-tax rounding, and returns a receipt. No runtime dependencies."
  spec.homepage = "https://github.com/Joyvis/checkout_tax"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 4.0"

  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["rubygems_mfa_required"] = "true"

  # Dir.glob instead of `git ls-files`, so the gem builds from an archive without .git.
  spec.files = Dir.glob(%w[lib/**/*.rb exe/* README.md LICENSE CHANGELOG.md])
  spec.bindir = "exe"
  spec.executables = Dir.glob("exe/*").map { |path| File.basename(path) }
  spec.require_paths = ["lib"]
end
