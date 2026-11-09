# frozen_string_literal: true

RSpec.describe CheckoutTax::Basket do
  it "holds line items in order" do
    first, second = build_list(:line_item, 2)

    expect(described_class.new(items: [first, second]).items).to eq([first, second])
  end

  it "is immutable, including its list of items" do
    basket = described_class.new(items: [build(:line_item)])

    expect([basket.frozen?, basket.items.frozen?]).to eq([true, true])
  end

  it "rejects an empty list" do
    expect { described_class.new(items: []) }.to raise_error(ArgumentError, /at least one/)
  end

  it "rejects anything that isn't a line item" do
    expect { described_class.new(items: [{ description: "book" }]) }.to raise_error(ArgumentError, /LineItem/)
  end
end
