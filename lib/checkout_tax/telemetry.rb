# frozen_string_literal: true

module CheckoutTax
  # Everything the calculator reports to the host: instrumentation events and log lines.
  # Talks to the injected logger and instrumenter only through their contracts.
  # See docs/adr/0008-observability-contracts.md.
  class Telemetry
    SOURCE = "checkout_tax"
    CONTRACTS = { logger: %i[warn error], instrumenter: %i[instrument] }.freeze

    def self.check_contract!(name, object, methods)
      return if methods.all? { |method| object.respond_to?(method) }

      raise ArgumentError, "#{name} must respond to #{methods.map { |method| "##{method}" }.join(", ")}"
    end

    def initialize(logger:, instrumenter:, log_format:)
      self.class.check_contract!(:logger, logger, CONTRACTS[:logger])
      self.class.check_contract!(:instrumenter, instrumenter, CONTRACTS[:instrumenter])
      unless LogLine::FORMATS.include?(log_format)
        raise ArgumentError, "log_format must be one of #{LogLine::FORMATS.inspect}"
      end

      @logger = logger
      @instrumenter = instrumenter
      @log_format = log_format
      freeze
    end

    def calculation(item_count:, correlation_id:, &)
      @instrumenter.instrument("calculate.#{SOURCE}", compact(item_count: item_count, correlation_id: correlation_id),
                               &)
    end

    def invalid_payload(errors, correlation_id:)
      @instrumenter.instrument("invalid_payload.#{SOURCE}",
                               compact(error_codes: errors.map(&:code), correlation_id: correlation_id)) { nil }
      log(:warn, event: "invalid_payload", correlation_id: correlation_id,
                 errors: errors.map { |error| { path: error.path, code: error.code } })
    end

    def unexpected_error(exception, correlation_id:)
      log(:error, event: "unexpected_error", correlation_id: correlation_id,
                  error_class: exception.class.name, message: exception.message)
    end

    private

    def log(level, **fields)
      @logger.public_send(level, LogLine.render(compact(source: SOURCE, **fields), format: @log_format))
    end

    def compact(**fields) = fields.compact
  end
end
