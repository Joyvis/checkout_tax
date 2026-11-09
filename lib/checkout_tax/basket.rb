# frozen_string_literal: true

module CheckoutTax
  Basket = Data.define(:items)

  # The line items of one checkout, in the caller's order.
  class Basket
    def initialize(items:)
      raise ArgumentError, "a basket needs at least one item" if items.empty?
      raise ArgumentError, "basket items must be LineItem instances" unless items.all?(LineItem)

      super(items: items.dup.freeze)
    end
  end
end
