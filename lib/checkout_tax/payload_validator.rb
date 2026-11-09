# frozen_string_literal: true

module CheckoutTax
  # Checks a parsed payload (string keys, as produced by JSON.parse) against the input contract
  # and returns every problem found. See docs/adr/0007-input-contract-and-validation.md.
  class PayloadValidator
    # Each check returns nil when the value is fine, or [code, message].
    ITEM_FIELD_CHECKS = {
      "description" => lambda do |value|
        return ["invalid_type", "must be a string"] unless value.is_a?(String)
        return ["invalid_encoding", "must be valid UTF-8"] unless LineItem.valid_text?(value)
        return ["blank", "must not be blank"] if value.strip.empty?

        if value.match?(LineItem::CONTROL_CHARACTERS)
          ["invalid_characters", "must not contain control characters such as line breaks or text-direction marks"]
        end
      end,
      "quantity" => lambda do |value|
        return ["invalid_type", "must be an integer"] unless value.is_a?(Integer)
        return ["out_of_range", "must be greater than 0"] unless value.positive?

        ["out_of_range", "must be at most #{LineItem::MAX_QUANTITY}"] if value > LineItem::MAX_QUANTITY
      end,
      "unit_price" => lambda do |value|
        unless value.is_a?(String) && value.match?(Money::DECIMAL_FORMAT)
          return ["invalid_format", "must be a decimal string with 2 places"]
        end

        # Compared by length (leading zeros ignored), so a huge number is never converted.
        max = LineItem::MAX_UNIT_PRICE.to_s
        ["out_of_range", "must be at most #{max}"] if value.sub(/\A0+(?=\d)/, "").length > max.length
      end,
      "tax_class" => lambda do |value|
        unless TaxClass::ALL.map(&:to_s).include?(value)
          ["unknown_value", "must be one of: #{TaxClass::ALL.join(", ")}"]
        end
      end,
      "imported" => lambda do |value|
        ["invalid_type", "must be true or false"] unless [true, false].include?(value)
      end,
      "reference" => lambda do |value|
        return ["invalid_type", "must be a string"] unless value.is_a?(String)

        ["invalid_encoding", "must be valid UTF-8"] unless LineItem.valid_text?(value)
      end
    }.freeze

    OPTIONAL_ITEM_FIELDS = %w[reference].freeze

    attr_reader :max_items

    def initialize(max_items:)
      unless max_items.is_a?(Integer) && max_items.positive?
        raise ArgumentError, "max_items must be a positive Integer, got #{max_items.inspect}"
      end

      @max_items = max_items
      freeze
    end

    def validate(payload)
      return [detail("", "invalid_type", "must be an object")] unless payload.is_a?(Hash)

      items = payload["items"]
      items_problem = check_items(items)
      return [detail("items", *items_problem)] if items_problem

      items.each_with_index.flat_map { |item, index| item_errors(item, "items[#{index}]") }
    end

    private

    def check_items(items)
      return ["missing", "is required"] if items.nil?
      return ["invalid_type", "must be an array"] unless items.is_a?(Array)
      return ["empty", "must contain at least one item"] if items.empty?

      ["too_many_items", "must contain at most #{max_items} items"] if items.size > max_items
    end

    def item_errors(item, path)
      return [detail(path, "invalid_type", "must be an object")] unless item.is_a?(Hash)

      ITEM_FIELD_CHECKS.filter_map do |field, check|
        problem = field_problem(item[field], field, check)
        detail("#{path}.#{field}", *problem) if problem
      end
    end

    def field_problem(value, field, check)
      return check.call(value) unless value.nil?

      ["missing", "is required"] unless OPTIONAL_ITEM_FIELDS.include?(field)
    end

    def detail(path, code, message) = ErrorDetail.new(path: path, code: code, message: message)
  end
end
