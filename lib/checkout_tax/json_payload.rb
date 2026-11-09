# frozen_string_literal: true

require "json"

module CheckoutTax
  # Adapter from a raw JSON body to the Hash the calculator takes. Checks the size first,
  # because parsing is where memory is spent. See docs/adr/0009-configuration-limits-and-thread-safety.md.
  module JsonPayload
    DEFAULT_MAX_BYTES = 1_000_000

    def self.parse(body, max_bytes: DEFAULT_MAX_BYTES)
      raise ArgumentError, "body must be a String, got #{body.class}" unless body.is_a?(String)

      if body.bytesize > max_bytes
        raise MalformedPayloadError.new(code: "payload_too_large", message: "payload is larger than #{max_bytes} bytes")
      end

      JSON.parse(body)
    rescue JSON::ParserError
      # The parser's own message can quote the body, so it is never passed on (ADR 0008).
      raise MalformedPayloadError.new(code: "malformed_json", message: "payload is not valid JSON")
    end
  end
end
