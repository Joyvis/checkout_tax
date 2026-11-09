# frozen_string_literal: true

module CheckoutTax
  # Default logger: discards everything. Ruby's Logger is a bundled gem since Ruby 4.0, so
  # depending on it would add a runtime dependency.
  module NullLogger
    def self.warn(_message) = nil
    def self.error(_message) = nil
  end

  # Default instrumenter: runs the block and publishes nothing.
  module NullInstrumenter
    def self.instrument(_name, _payload) = yield
  end
end
