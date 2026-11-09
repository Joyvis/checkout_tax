# frozen_string_literal: true

module CheckoutTax
  # Public entry point. Build one instance at boot with the configuration you need, then call it
  # from any thread. See docs/adr/0009-configuration-limits-and-thread-safety.md.
  class Calculator
    DEFAULT_RULES = [TaxRules::BasicSalesTax.new, TaxRules::ImportDuty.new].freeze
    DEFAULT_MAX_ITEMS = 1_000
    DEFAULT_LOG_FORMAT = :json
    RULE_CONTRACT = %i[applies_to? rate].freeze

    def initialize(rules: DEFAULT_RULES, max_items: DEFAULT_MAX_ITEMS, logger: NullLogger,
                   instrumenter: NullInstrumenter, log_format: DEFAULT_LOG_FORMAT)
      rules.each { |rule| Telemetry.check_contract!(:rules, rule, RULE_CONTRACT) }

      @validator = PayloadValidator.new(max_items: max_items)
      @receipt_builder = ReceiptBuilder.new(tax_policy: TaxPolicy.new(rules: rules))
      @telemetry = Telemetry.new(logger: logger, instrumenter: instrumenter, log_format: log_format)
      freeze
    end

    # Takes a payload Hash (string or symbol keys) and returns a Receipt.
    # Raises InvalidPayloadError when the payload breaks the contract. Any other exception is a
    # bug: it is logged and re-raised unchanged.
    def call(payload, correlation_id: nil)
      payload = stringify_keys(payload)
      @telemetry.calculation(item_count: item_count(payload), correlation_id: correlation_id) do
        compute(payload, correlation_id)
      end
    rescue Error
      raise
    rescue StandardError => e
      @telemetry.unexpected_error(e, correlation_id: correlation_id)
      raise
    end

    private

    def compute(payload, correlation_id)
      errors = @validator.validate(payload)
      reject(errors, correlation_id) unless errors.empty?

      @receipt_builder.build(BasketBuilder.build(payload))
    end

    def reject(errors, correlation_id)
      @telemetry.invalid_payload(errors, correlation_id: correlation_id)
      raise InvalidPayloadError, errors
    end

    # JSON.parse yields string keys; Ruby callers often use symbols. Values are left untouched.
    def stringify_keys(payload)
      return payload unless payload.is_a?(Hash)

      payload = payload.transform_keys(&:to_s)
      items = payload["items"]
      return payload unless items.is_a?(Array)

      payload.merge("items" => items.map { |item| item.is_a?(Hash) ? item.transform_keys(&:to_s) : item })
    end

    def item_count(payload)
      items = payload["items"] if payload.is_a?(Hash)
      items.size if items.is_a?(Array)
    end
  end
end
