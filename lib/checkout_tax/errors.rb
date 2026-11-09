# frozen_string_literal: true

module CheckoutTax
  # One problem found in a payload. `path` points at the field, e.g. "items[0].unit_price".
  ErrorDetail = Data.define(:path, :code, :message)

  # Base class for errors callers are expected to handle (e.g. as HTTP 422). Anything else
  # raised by the library is a bug. See docs/adr/0007-input-contract-and-validation.md.
  class Error < StandardError
    def code = raise(NotImplementedError, "#{self.class} must define #code")

    def details = []

    def to_h = { error: { code: code, message: message, details: details.map(&:to_h) } }
  end

  # The payload couldn't be read at all: too large, or not valid JSON.
  class MalformedPayloadError < Error
    attr_reader :code

    def initialize(code:, message:)
      @code = code
      super(message)
    end
  end

  # The payload was read but breaks the contract. Lists every problem found.
  class InvalidPayloadError < Error
    attr_reader :details

    def initialize(details)
      @details = details.dup.freeze
      summary = details.map { |detail| "#{detail.path} #{detail.message}" }.join("; ")
      super("payload has #{details.size} #{details.one? ? "error" : "errors"}: #{summary}")
    end

    def code = "invalid_payload"
  end
end
