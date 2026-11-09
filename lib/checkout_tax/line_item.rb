# frozen_string_literal: true

module CheckoutTax
  LineItem = Data.define(:description, :quantity, :unit_price, :tax_class, :imported, :reference)

  # One cart line. Rejects invalid state on construction, so an invalid item can't exist even
  # when the library is used without JSON. See docs/adr/0007-input-contract-and-validation.md.
  class LineItem
    # Line breaks and other control characters would forge receipt lines; text-direction marks
    # (U+202A-U+202E, U+2066-U+2069) can visually reorder what a receipt shows.
    CONTROL_CHARACTERS = /[[:cntrl:]\u202A-\u202E\u2066-\u2069]/
    # Large enough for any real cart; bounded because formatting huge integers costs CPU.
    MAX_QUANTITY = 1_000_000_000
    MAX_UNIT_PRICE = Money.new(cents: 99_999_999_999) # 999999999.99

    # UTF-8 (or plain ASCII in any encoding), so it can be printed and serialised safely.
    def self.valid_text?(value)
      value.is_a?(String) && value.valid_encoding? && (value.encoding == Encoding::UTF_8 || value.ascii_only?)
    end

    INVARIANTS = {
      description: ->(value) { valid_text?(value) && !value.strip.empty? && !value.match?(CONTROL_CHARACTERS) },
      quantity: ->(value) { value.is_a?(Integer) && value.between?(1, MAX_QUANTITY) },
      unit_price: ->(value) { value.is_a?(Money) && value.cents <= MAX_UNIT_PRICE.cents },
      tax_class: ->(value) { TaxClass.valid?(value) },
      imported: ->(value) { [true, false].include?(value) },
      reference: ->(value) { value.nil? || valid_text?(value) }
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
