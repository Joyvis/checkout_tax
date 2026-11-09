# frozen_string_literal: true

module CheckoutTax
  TaxPolicy = Data.define(:rules)

  # Tax on one unit of an item: each applicable rule's amount is rounded up to the nearest 0.05
  # on its own, then the amounts are summed. See docs/adr/0005-rounding.md.
  class TaxPolicy
    def initialize(rules:)
      super(rules: rules.dup.freeze)
    end

    def unit_tax(item)
      rules.select { |rule| rule.applies_to?(item) }
           .sum(Money.zero) { |rule| item.unit_price.percent_rounded_up(rule.rate) }
    end
  end
end
