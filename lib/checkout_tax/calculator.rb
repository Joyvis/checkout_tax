# frozen_string_literal: true

module CheckoutTax
  # Public entry point. Build one instance at boot with the configuration you need, then call it
  # from any thread. See docs/adr/0009-configuration-limits-and-thread-safety.md.
  class Calculator
    DEFAULT_RULES = [TaxRules::BasicSalesTax.new, TaxRules::ImportDuty.new].freeze
    DEFAULT_MAX_ITEMS = 1_000
    RULE_CONTRACT = %i[applies_to? rate].freeze

    def initialize(rules: DEFAULT_RULES, max_items: DEFAULT_MAX_ITEMS)
      check_rules!(rules)

      @validator = PayloadValidator.new(max_items: max_items)
      @receipt_builder = ReceiptBuilder.new(tax_policy: TaxPolicy.new(rules: rules))
      freeze
    end

    # Takes a payload Hash (string keys, as from JSON.parse) and returns a Receipt.
    # Raises InvalidPayloadError when the payload breaks the contract.
    def call(payload)
      errors = @validator.validate(payload)
      raise InvalidPayloadError, errors unless errors.empty?

      @receipt_builder.build(BasketBuilder.build(payload))
    end

    private

    def check_rules!(rules)
      rules.each do |rule|
        next if RULE_CONTRACT.all? { |method| rule.respond_to?(method) }

        raise ArgumentError, "rules must respond to #{RULE_CONTRACT.map { |m| "##{m}" }.join(" and ")}, " \
                             "got #{rule.inspect}"
      end
    end
  end
end
