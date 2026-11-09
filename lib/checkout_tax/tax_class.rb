# frozen_string_literal: true

module CheckoutTax
  # The tax classification vocabulary owned by this library. Callers map their catalog
  # categories to it. See docs/adr/0003-tax-classification.md.
  module TaxClass
    ALL = %i[books food medical general].freeze

    def self.valid?(value) = ALL.include?(value)
  end
end
