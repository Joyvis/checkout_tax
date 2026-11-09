# frozen_string_literal: true

module CheckoutTax
  Receipt = Data.define(:lines, :sales_taxes, :total)

  # The result of a calculation: one line per item, in the basket's order, and the totals.
  # All amounts are Money.
  class Receipt
    # unit_tax is the tax on one unit; line_tax and line_total cover the whole quantity.
    Line = Data.define(:item, :unit_tax, :line_tax, :line_total)

    def initialize(lines:, sales_taxes:, total:)
      super(lines: lines.dup.freeze, sales_taxes: sales_taxes, total: total)
    end
  end
end
