# frozen_string_literal: true

RSpec.describe CheckoutTax::TaxRules::BasicSalesTax do
  subject(:rule) { described_class.new }

  it "charges 10% by default" do
    expect(rule.rate).to eq(10)
  end

  it "applies to general items" do
    expect(rule.applies_to?(build(:line_item, tax_class: :general))).to be(true)
  end

  %i[books food medical].each do |tax_class|
    it "exempts #{tax_class}" do
      expect(rule.applies_to?(build(:line_item, tax_class: tax_class))).to be(false)
    end
  end

  it "ignores whether the item is imported" do
    expect(rule.applies_to?(build(:line_item, :imported, tax_class: :general))).to be(true)
  end

  it "accepts a different rate and exempt set" do
    custom = described_class.new(rate: 7, exempt: %i[books])

    expect([custom.rate, custom.applies_to?(build(:line_item, tax_class: :food))]).to eq([7, true])
  end

  it "is immutable" do
    expect(rule).to be_frozen
  end

  [7.5, -1].each do |rate|
    it "rejects rate = #{rate.inspect}" do
      expect { described_class.new(rate: rate) }.to raise_error(ArgumentError, /rate/)
    end
  end

  it "rejects exempt classes outside the vocabulary" do
    expect { described_class.new(exempt: %i[groceries]) }.to raise_error(ArgumentError, /exempt/)
  end
end
