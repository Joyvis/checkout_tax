# frozen_string_literal: true

module CheckoutTax
  Money = Data.define(:cents)

  # A non-negative amount in integer cents, in the caller's single implicit currency.
  # See docs/adr/0006-money-representation.md.
  class Money
    DECIMAL_FORMAT = /\A(\d+)\.(\d{2})\z/
    ROUNDING_STEP_CENTS = 5

    def self.parse(string)
      match = DECIMAL_FORMAT.match(string) if string.is_a?(String)
      raise ArgumentError, "expected a decimal string with 2 places, got #{string.inspect}" unless match

      new(cents: (Integer(match[1], 10) * 100) + Integer(match[2], 10))
    end

    def self.zero = new(cents: 0)

    def initialize(cents:)
      unless cents.is_a?(Integer) && cents >= 0
        raise ArgumentError, "cents must be a non-negative Integer, got #{cents.inspect}"
      end

      super
    end

    def +(other) = Money.new(cents: cents + other.cents)

    def *(other)
      raise ArgumentError, "factor must be an Integer, got #{other.inspect}" unless other.is_a?(Integer)

      Money.new(cents: cents * other)
    end

    # rate% of this amount, rounded up to the nearest 0.05.
    def percent_rounded_up(rate)
      step_divisor = 100 * ROUNDING_STEP_CENTS
      Money.new(cents: (cents * rate).ceildiv(step_divisor) * ROUNDING_STEP_CENTS)
    end

    def to_s = format("%<units>d.%<cents>02d", units: cents / 100, cents: cents % 100)
  end
end
