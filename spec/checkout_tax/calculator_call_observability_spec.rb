# frozen_string_literal: true

RSpec.describe CheckoutTax::Calculator, "#call" do
  let(:logger) { strict_logger }
  let(:events) { [] }
  let(:calculator) { described_class.new(logger: logger, instrumenter: recording_instrumenter(events)) }
  let(:valid) { build(:payload) }
  let(:invalid) { build(:payload, items: [build(:item_payload, quantity: 0)]) }

  def attempt(payload, using: calculator, **)
    using.call(payload, **)
  rescue StandardError
    nil
  end

  describe "a successful calculation" do
    it "publishes calculate.checkout_tax with the item count and correlation id" do
      calculator.call(valid, correlation_id: "abc-123")

      expect(events).to eq([["calculate.checkout_tax", { item_count: 1, correlation_id: "abc-123" }]])
    end

    it "logs nothing" do
      calculator.call(valid)

      expect(logger).not_to have_received(:warn)
    end

    it "omits the correlation id when none is given" do
      calculator.call(valid)

      expect(events.first.last).to eq(item_count: 1)
    end
  end

  describe "an invalid payload" do
    it "publishes invalid_payload.checkout_tax with the error codes" do
      attempt(invalid, correlation_id: "abc-123")

      expect(events.last).to eq(["invalid_payload.checkout_tax",
                                 { error_codes: ["out_of_range"], correlation_id: "abc-123" }])
    end

    it "logs a warning as JSON by default, with paths and codes only" do
      attempt(invalid, correlation_id: "abc-123")

      expect(logger).to have_received(:warn).with(
        '{"source":"checkout_tax","event":"invalid_payload","correlation_id":"abc-123",' \
        '"errors":[{"path":"items[0].quantity","code":"out_of_range"}]}'
      )
    end

    it "logs logfmt when configured" do
      attempt(invalid, using: described_class.new(logger: logger, log_format: :logfmt))

      expect(logger).to have_received(:warn)
        .with("source=checkout_tax event=invalid_payload errors=items[0].quantity:out_of_range")
    end

    it "still raises the library error" do
      expect { calculator.call(invalid) }.to raise_error(CheckoutTax::InvalidPayloadError)
    end
  end

  describe "an unexpected exception" do
    let(:calculator) do
      broken_rule = Struct.new(:rate) { def applies_to?(_item) = raise(NoMethodError, "boom") }.new(10)
      described_class.new(logger: logger, rules: [broken_rule])
    end

    it "re-raises it unchanged" do
      expect { calculator.call(valid) }.to raise_error(NoMethodError, "boom")
    end

    it "logs it at error level" do
      attempt(valid, correlation_id: "abc-123")

      expect(logger).to have_received(:error).with(
        '{"source":"checkout_tax","event":"unexpected_error","correlation_id":"abc-123",' \
        '"error_class":"NoMethodError","message":"boom"}'
      )
    end
  end

  describe "collaborator contracts" do
    it "rejects a logger without #warn and #error" do
      expect do
        described_class.new(logger: Object.new)
      end.to raise_error(ArgumentError, /logger must respond to #warn, #error/)
    end

    it "rejects an instrumenter without #instrument" do
      expect { described_class.new(instrumenter: Object.new) }.to raise_error(ArgumentError, /instrumenter/)
    end

    it "rejects an unknown log format" do
      expect { described_class.new(log_format: :xml) }.to raise_error(ArgumentError, /log_format/)
    end

    it "works with no collaborators at all" do
      expect(described_class.new.call(valid).total.to_s).to eq("16.49")
    end
  end
end
