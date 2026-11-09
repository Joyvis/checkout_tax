# frozen_string_literal: true

module CheckoutTax
  module TaxRules
    BasicSalesTax = Data.define(:rate, :exempt)

    # Basic sales tax: applies to every item whose tax class isn't exempt.
    # See docs/adr/0004-tax-rules-as-composable-objects.md.
    class BasicSalesTax
      DEFAULT_RATE = 10
      DEFAULT_EXEMPT = %i[books food medical].freeze

      def initialize(rate: DEFAULT_RATE, exempt: DEFAULT_EXEMPT)
        TaxRules.check_rate!(rate)
        unless exempt.all? { |tax_class| TaxClass.valid?(tax_class) }
          raise ArgumentError, "exempt must list known tax classes, got #{exempt.inspect}"
        end

        super(rate: rate, exempt: exempt.dup.freeze)
      end

      def applies_to?(item) = !exempt.include?(item.tax_class)
    end
  end
end
