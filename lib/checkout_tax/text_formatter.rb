# frozen_string_literal: true

module CheckoutTax
  # Renders a receipt as text: one "<quantity> <description>: <line total>" line per item, then
  # the sales taxes and the total.
  module TextFormatter
    def self.render(receipt)
      lines = receipt.lines.map { |line| "#{line.item.quantity} #{line.item.description}: #{line.line_total}" }
      lines << "Sales Taxes: #{receipt.sales_taxes}"
      lines << "Total: #{receipt.total}"
      "#{lines.join("\n")}\n"
    end
  end
end
