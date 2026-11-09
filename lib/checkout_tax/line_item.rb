# frozen_string_literal: true

module CheckoutTax
  LineItem = Data.define(:description, :quantity, :unit_price, :tax_class, :imported, :reference)

  # One cart line. Rejects invalid state on construction, so an invalid item can't exist even
  # when the library is used without JSON. See docs/adr/0007-input-contract-and-validation.md.
  class LineItem
    CONTROL_CHARACTERS = /[[:cntrl:]]/

    INVARIANTS = {
      description: ->(value) { value.is_a?(String) && !value.strip.empty? && !value.match?(CONTROL_CHARACTERS) },
      quantity: ->(value) { value.is_a?(Integer) && value.positive? },
      unit_price: ->(value) { value.is_a?(Money) },
      tax_class: ->(value) { TaxClass.valid?(value) },
      imported: ->(value) { [true, false].include?(value) },
      reference: ->(value) { value.nil? || value.is_a?(String) }
    }.freeze

    def initialize(reference: nil, **attributes)
      attributes[:reference] = reference
      INVARIANTS.each do |field, valid|
        raise ArgumentError, "invalid #{field}: #{attributes[field].inspect}" unless valid.call(attributes[field])
      end

      super(**attributes)
    end

    def imported? = imported
  end
end
