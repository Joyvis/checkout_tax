# frozen_string_literal: true

module CheckoutTax
  # Maps a payload that already passed PayloadValidator to domain objects.
  module BasketBuilder
    def self.build(payload)
      Basket.new(items: payload.fetch("items").map { |item| line_item(item) })
    end

    def self.line_item(item)
      LineItem.new(
        description: item.fetch("description"),
        quantity: item.fetch("quantity"),
        unit_price: Money.parse(item.fetch("unit_price")),
        tax_class: item.fetch("tax_class").to_sym,
        imported: item.fetch("imported"),
        reference: item["reference"]
      )
    end
    private_class_method :line_item
  end
end
