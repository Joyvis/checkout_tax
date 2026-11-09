# frozen_string_literal: true

RSpec.describe CheckoutTax::JsonPayload do
  it "parses JSON into a Hash with string keys" do
    expect(described_class.parse('{"items":[]}')).to eq("items" => [])
  end

  it "leaves non-object JSON to the validator" do
    expect(described_class.parse("[1, 2]")).to eq([1, 2])
  end

  it "rejects invalid JSON" do
    expect { described_class.parse("{items:") }.to raise_error(
      an_instance_of(CheckoutTax::MalformedPayloadError).and(having_attributes(code: "malformed_json"))
    )
  end

  it "never echoes the body in the error message" do
    expect { described_class.parse('{"secret-value') }
      .to raise_error(CheckoutTax::MalformedPayloadError, "payload is not valid JSON")
  end

  it "rejects a payload over the byte limit before parsing it" do
    allow(JSON).to receive(:parse)

    expect { described_class.parse("x" * 11, max_bytes: 10) }.to raise_error(
      an_instance_of(CheckoutTax::MalformedPayloadError).and(having_attributes(code: "payload_too_large"))
    )
  end

  it "counts bytes, not characters" do
    expect { described_class.parse('"ééééé"', max_bytes: 10) }
      .to raise_error(CheckoutTax::MalformedPayloadError, /larger than 10 bytes/)
  end

  it "defaults to a 1 MB limit" do
    expect(described_class::DEFAULT_MAX_BYTES).to eq(1_000_000)
  end

  it "requires a string" do
    expect { described_class.parse(nil) }.to raise_error(ArgumentError, /String/)
  end
end
