# frozen_string_literal: true

RSpec.describe CheckoutTax::Calculator do
  subject(:calculator) { described_class.new }

  let(:payload) do
    build(:payload, items: [
            build(:item_payload, description: "imported bottle of perfume", unit_price: "47.50", imported: true),
            build(:item_payload, description: "book", quantity: 2, unit_price: "12.49", tax_class: "books")
          ])
  end

  it "returns a receipt for a valid payload" do
    receipt = calculator.call(payload)

    expect([receipt.lines.map { |line| line.line_total.to_s }, receipt.sales_taxes.to_s, receipt.total.to_s])
      .to eq([["54.65", "24.98"], "7.15", "79.63"])
  end

  it "accepts symbol keys from Ruby callers" do
    symbol_keyed = { items: [{ description: "book", quantity: 2, unit_price: "12.49", tax_class: "books",
                               imported: false, reference: "line-1" }] }

    expect(calculator.call(symbol_keyed).lines.first.item.reference).to eq("line-1")
  end

  it "raises InvalidPayloadError with every problem" do
    invalid = build(:payload, items: [build(:item_payload, quantity: 0, tax_class: "toys")])

    expect { calculator.call(invalid) }.to raise_error(
      an_instance_of(CheckoutTax::InvalidPayloadError).and(
        having_attributes(details: [having_attributes(code: "out_of_range"), having_attributes(code: "unknown_value")])
      )
    )
  end

  it "treats invalid UTF-8 in a JSON body as invalid input, not as a bug" do
    body = %({"items":[{"description":"caf\xC3","quantity":1,"unit_price":"1.00",) +
           %("tax_class":"general","imported":false}]})

    expect { calculator.call(CheckoutTax::JsonPayload.parse(body.b)) }.to raise_error(CheckoutTax::InvalidPayloadError)
  end

  it "applies the configured item limit" do
    small = described_class.new(max_items: 1)

    expect { small.call(payload) }.to raise_error(CheckoutTax::InvalidPayloadError, /at most 1 items/)
  end

  it "uses the default rules unless others are given" do
    expect(described_class::DEFAULT_RULES.map(&:class))
      .to eq([CheckoutTax::TaxRules::BasicSalesTax, CheckoutTax::TaxRules::ImportDuty])
  end

  it "accepts custom rules honouring the rule contract" do
    no_taxes = described_class.new(rules: [])

    expect(no_taxes.call(payload).sales_taxes).to eq(CheckoutTax::Money.zero)
  end

  it "rejects rules that don't honour the contract" do
    expect { described_class.new(rules: [Object.new]) }.to raise_error(ArgumentError, /applies_to\?/)
  end

  it "is immutable, so one instance can be shared" do
    expect(calculator).to be_frozen
  end
end
