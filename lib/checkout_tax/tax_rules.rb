# frozen_string_literal: true

module CheckoutTax
  # Tax rules share a two-method contract: `applies_to?(item)` and `rate` (an integer
  # percentage). Any object honouring it can be passed to the calculator.
  # See docs/adr/0004-tax-rules-as-composable-objects.md.
  module TaxRules
    def self.check_rate!(rate)
      return if rate.is_a?(Integer) && rate >= 0

      raise ArgumentError, "rate must be a non-negative Integer, got #{rate.inspect}"
    end
  end
end

require_relative "tax_rules/basic_sales_tax"
require_relative "tax_rules/import_duty"
