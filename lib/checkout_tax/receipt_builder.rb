# frozen_string_literal: true

module CheckoutTax
  ReceiptBuilder = Data.define(:tax_policy)

  # Turns a basket into a receipt. Each line is computed on its own (unit tax times quantity);
  # the totals are sums of the lines.
  class ReceiptBuilder
    def build(basket)
      lines = basket.items.map { |item| line_for(item) }

      Receipt.new(
        lines: lines,
        sales_taxes: lines.sum(Money.zero, &:line_tax),
        total: lines.sum(Money.zero, &:line_total)
      )
    end

    private

    def line_for(item)
      unit_tax = tax_policy.unit_tax(item)

      Receipt::Line.new(
        item: item,
        unit_tax: unit_tax,
        line_tax: unit_tax * item.quantity,
        line_total: (item.unit_price + unit_tax) * item.quantity
      )
    end
  end
end
