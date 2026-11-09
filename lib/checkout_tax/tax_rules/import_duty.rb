# frozen_string_literal: true

module CheckoutTax
  module TaxRules
    ImportDuty = Data.define(:rate)

    # Import duty: applies to every imported item, with no exemptions.
    # See docs/adr/0004-tax-rules-as-composable-objects.md.
    class ImportDuty
      DEFAULT_RATE = 5

      def initialize(rate: DEFAULT_RATE)
        TaxRules.check_rate!(rate)

        super
      end

      def applies_to?(item) = item.imported?
    end
  end
end
