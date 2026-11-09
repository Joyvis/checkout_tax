# frozen_string_literal: true

module CheckoutTax
  # Renders a receipt as the response Hash of the API contract, with money as strings.
  # See docs/adr/0007-input-contract-and-validation.md.
  module ReceiptSerializer
    def self.call(receipt)
      {
        items: receipt.lines.map { |line| item(line) },
        sales_taxes: receipt.sales_taxes.to_s,
        total: receipt.total.to_s
      }
    end

    def self.item(line)
      item = line.item
      {
        reference: item.reference,
        description: item.description,
        quantity: item.quantity,
        unit_price: item.unit_price.to_s,
        unit_tax: line.unit_tax.to_s,
        line_total: line.line_total.to_s
      }.compact
    end
    private_class_method :item
  end
end
