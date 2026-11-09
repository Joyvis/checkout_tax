# frozen_string_literal: true

require "json"

module CheckoutTax
  # Renders a structured log event as a single line, as JSON or logfmt.
  # See docs/adr/0008-observability-contracts.md.
  module LogLine
    FORMATS = %i[json logfmt].freeze
    LOGFMT_NEEDS_QUOTES = /[\s="]/

    def self.render(fields, format:)
      case format
      when :json then JSON.generate(fields)
      when :logfmt then fields.map { |key, value| "#{key}=#{logfmt_value(value)}" }.join(" ")
      else raise ArgumentError, "unknown log format #{format.inspect}"
      end
    end

    # Lists of hashes (e.g. errors) flatten to "a:b,c:d".
    def self.logfmt_value(value)
      text = value.is_a?(Array) ? value.map { |entry| entry.values.join(":") }.join(",") : value.to_s
      text.match?(LOGFMT_NEEDS_QUOTES) ? text.inspect : text
    end
    private_class_method :logfmt_value
  end
end
