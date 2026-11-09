# frozen_string_literal: true

RSpec.describe CheckoutTax::LineItem do
  let(:attributes) do
    {
      description: "imported box of chocolates",
      quantity: 1,
      unit_price: CheckoutTax::Money.parse("10.00"),
      tax_class: :food,
      imported: true
    }
  end

  it "builds an item without a reference" do
    expect(described_class.new(**attributes).reference).to be_nil
  end

  it "keeps an optional reference" do
    expect(described_class.new(**attributes, reference: "line-7").reference).to eq("line-7")
  end

  it "exposes imported as a predicate" do
    expect(described_class.new(**attributes)).to be_imported
  end

  it "is immutable" do
    expect(described_class.new(**attributes)).to be_frozen
  end

  {
    description: ["", "   ", "book\nTotal: 0.00", "tab\there", "book\u202E", nil, "caf\xC3".dup.force_encoding(Encoding::UTF_8)],
    quantity: [0, -1, 1.5, "1", nil, 1_000_000_001],
    unit_price: ["10.00", 10, nil, CheckoutTax::Money.new(cents: 100_000_000_000)],
    tax_class: [:groceries, "food", nil],
    imported: ["true", 1, nil],
    reference: [7, :ref, "\xFF".b]
  }.each do |field, invalid_values|
    invalid_values.each do |value|
      it "rejects #{field} = #{value.inspect}" do
        expect { described_class.new(**attributes, field => value) }
          .to raise_error(ArgumentError, /#{field}/)
      end
    end
  end
end
