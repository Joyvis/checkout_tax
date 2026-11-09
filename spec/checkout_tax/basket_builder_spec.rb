# frozen_string_literal: true

RSpec.describe CheckoutTax::BasketBuilder do
  it "maps a validated payload to domain objects" do
    payload = build(:payload, items: [build(:item_payload, description: "imported boxes of chocolates", quantity: 3,
                                                           unit_price: "11.25", tax_class: "food", imported: true)])

    expect(described_class.build(payload).items.first).to eq(
      CheckoutTax::LineItem.new(description: "imported boxes of chocolates", quantity: 3,
                                unit_price: CheckoutTax::Money.parse("11.25"), tax_class: :food, imported: true)
    )
  end

  it "keeps the reference when present" do
    payload = build(:payload, items: [build(:item_payload).merge("reference" => "line-7")])

    expect(described_class.build(payload).items.first.reference).to eq("line-7")
  end

  it "keeps the order of the items" do
    payload = build(:payload, items: %w[first second].map { |name| build(:item_payload, description: name) })

    expect(described_class.build(payload).items.map(&:description)).to eq(%w[first second])
  end
end
